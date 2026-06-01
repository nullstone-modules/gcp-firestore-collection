# gcp-firestore-collection
Adds a collection with TTL to a Firestore database and grants a GCP app access.

This capability attaches an application to a `gcp-firestore` datastore. It:

- Provisions a TTL policy on a collection in the attached database, so the
  collection can be used as a key=value store with expiration,
- Grants the app's service account database-scoped access, and
- Injects the database, collection, and TTL field as environment variables so
  the app knows where to read/write.

Firestore client libraries authenticate via Application Default Credentials
(the app's service account), so no credentials or secrets are injected — only
configuration.

## Data model

Firestore is schemaless — the collection and its documents are created by your
app at write time. This module provisions only the TTL policy and access. The
intended shape:

```
collection: "cache"               (var.collection)
  document <your-key>:
    value:    <your value>        (any field(s) your app writes)
    expireAt: <Timestamp>         (var.ttl_field — drives expiration)
```

- **Key** → the document id
- **Value** → field(s) on the document
- **Expiration** → a timestamp field that the TTL policy watches

## TTL behavior

When `enable_ttl` is `true` (the default), a TTL policy is created on
`(collection, ttl_field)`. Set `ttl_field` (default `expireAt`) to a future
timestamp on each document and Firestore will delete the document automatically
once that time passes.

> **Important:** Firestore TTL is a cleanup mechanism, not precise expiration.
> Expired documents are deleted *within ~24–72 hours* of their expiration time,
> not at the exact instant. If your application requires strict expiration
> semantics, it should also filter reads on `ttl_field > now` and treat any
> document whose `ttl_field` has passed as absent.

## IAM

Access is granted with a **database-scoped** IAM binding. The role is attached
at the project level (Firestore has no per-database IAM resource), but an IAM
condition restricts it to this specific database:

```
resource.type == "firestore.googleapis.com/Database" &&
resource.name == "projects/<project>/databases/<database_id>"
```

This prevents the app from reaching other Firestore databases in the same
project. (Firestore IAM cannot be scoped below the database level, so the app
can read/write any collection in the database.)

| `read_only` | role granted |
|---|---|
| `false` (default) | `roles/datastore.user` (read & write) |
| `true` | `roles/datastore.viewer` (read only) |

## Injected environment variables

| Variable | Description |
|---|---|
| `FIRESTORE_DATABASE_ID` | Named Firestore database id |
| `FIRESTORE_COLLECTION` | Collection provisioned by this capability |
| `FIRESTORE_TTL_FIELD` | Timestamp field that drives expiration |

## Example application usage (TTL document)

```js
// Node.js — @google-cloud/firestore
const { Firestore, Timestamp } = require('@google-cloud/firestore');

const db = new Firestore({ databaseId: process.env.FIRESTORE_DATABASE_ID });

const col = process.env.FIRESTORE_COLLECTION;     // "cache"
const ttlField = process.env.FIRESTORE_TTL_FIELD; // "expireAt"

async function set(key, value, ttlSeconds) {
  await db.collection(col).doc(key).set({
    value,
    [ttlField]: Timestamp.fromMillis(Date.now() + ttlSeconds * 1000),
  });
}

async function get(key) {
  const snap = await db.collection(col).doc(key).get();
  if (!snap.exists) return null;
  const data = snap.data();
  // Filter at read time for strict expiration semantics.
  if (data[ttlField] && data[ttlField].toMillis() <= Date.now()) return null;
  return data.value;
}
```
