# JSON validation

The first script runs [schema-once](https://www.npmjs.com/package/schema-once) on one JSON document. The second uses `jq` to greet the customer. These dependencies are specific to this example.

With Node 22.18 or later and `jq` installed, run from the repository root.

```bash
npm install -g schema-once@0.8.0
printf '%s\n' '{"name":"Ada"}' | ./dirflow.sh examples/11-json-validation
```

Expected output is `Hello, Ada!`. Try a numeric name to see the validation failure.

```bash
printf '%s\n' '{"name":42}' | ./dirflow.sh examples/11-json-validation
```

The validator reports `schema-once: stdin/name: must be string` on stderr. Dirflow exits with status 1 before starting the greeting script.
