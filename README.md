# crazyzone

## Restore Sealed Secrets keys

After restoring the cluster, restore the original sealing keys so the Sealed
Secrets controller can decrypt the existing manifests. Place the backed-up
certificate and private key in `config/sealed-secrets/tls.crt` and
`config/sealed-secrets/tls.key`. Keep the private key out of Git.

Check the target cluster and test the key without printing decrypted credentials:

```sh
kubectl config current-context
kubeseal --recovery-unseal \
  --recovery-private-key config/sealed-secrets/tls.key \
  < applications/charts/backend-services/postgresql/templates/postgresql-secret.yaml \
  > /dev/null
```

If decryption fails, locate the matching original key before continuing. Strictly
scoped sealed secrets also require their original names and namespaces.

Import the key as an additional TLS Secret in the controller's namespace, label
it for discovery, then restart the controller to load it. Keep existing keys so
secrets encrypted with those keys remain recoverable. Use a distinct Secret name
for each different key pair; the name below identifies the November 2024 backup.

```sh
set -o pipefail
kubectl -n kube-system create secret tls sealed-secrets-restored-fedd3209 \
  --cert=config/sealed-secrets/tls.crt \
  --key=config/sealed-secrets/tls.key \
  --dry-run=client -o yaml \
  | kubectl label --local -f - \
      sealedsecrets.bitnami.com/sealed-secrets-key=active -o yaml \
  | kubectl apply --server-side -f -

kubectl -n kube-system rollout restart deployment/sealed-secrets-controller
kubectl -n kube-system rollout status deployment/sealed-secrets-controller --timeout=60s
```

Verify that the restored sealed secrets report `True` and the PostgreSQL Secret
exists, without displaying its values:

```sh
kubectl get sealedsecrets -A \
  -o 'custom-columns=NAMESPACE:.metadata.namespace,NAME:.metadata.name,SYNCED:.status.conditions[0].status,MESSAGE:.status.conditions[0].message'
kubectl -n services get secret postgresql-secret
```

See the [official Sealed Secrets backup and recovery instructions](https://github.com/bitnami/sealed-secrets#how-can-i-do-a-backup-of-my-sealedsecrets).
