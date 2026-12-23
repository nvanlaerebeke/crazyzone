# Synology TLS Certificate Sync

A Kubernetes CronJob that pushes TLS certificates from the cluster to a Synology NAS via NFS. A DSM Task Scheduler on the NAS picks up the certificates and applies them.

## Architecture

```
K8s CronJob (05:00 daily)              NAS Task Scheduler (every 5 min)
     │                                       │
     │  Writes tls.crt → fullchain.pem       │  Checks if files exist
     │  Writes tls.key → privkey.pem         │  Compares fingerprints
     │  to NFS mount                         │  If different: copies to
     │  /volume1/docker-storage/cert/        │  /usr/syno/etc/certificate/_archive/
     │                                       │  Restarts nginx, cleans up
```

No SSH required. The cluster writes to an NFS share; the NAS reads from the same share.

## Kubernetes Side

### Resources Created

| Resource | Name | Description |
|----------|------|-------------|
| PersistentVolume | `synology-cert-storage` | NFS mount of `/volume1/docker-storage/cert` on `nas.crazyzone.be` |
| PersistentVolumeClaim | `synology-cert-claim` | Claim for the NFS volume |
| CronJob | `sync-synology` | Writes cert files to NFS every night at 05:00 |

### Prerequisites

- The `crazyzone-be-tls` secret must exist in the `operations` namespace (created by cert-manager + reflector)
- The NFS export `/volume1/docker-storage/cert` must exist on the Synology NAS
- NFS export must allow write access from the cluster

## NAS Side Setup

### Step 1: Create the NFS share

On the Synology NAS, create the directory and NFS export:

```sh
# As root via SSH
mkdir -p /volume1/docker-storage/cert
```

Then in DSM: **Control Panel → File Services → NFS → Create**, export `/volume1/docker-storage/cert` with read-write access.

### Step 2: Create the Task Scheduler task

Go to **Control Panel → Task Scheduler → Create → Scheduled Task → User-defined script**

| Field | Value |
|-------|-------|
| **Name** | `Synology Cert Sync` |
| **User** | `root` (from dropdown) |
| **Schedule** | Every 5 minutes: `*/5 * * * *` |

### Step 3: Paste the script

In **Task Settings → Run command**, paste:

```sh
UPLOAD_DIR="/volume1/docker-storage/cert"
ARCHIVE="/usr/syno/etc/certificate/_archive"

# Exit if no cert files uploaded
[ -f "$UPLOAD_DIR/fullchain.pem" ] || exit 0
[ -f "$UPLOAD_DIR/privkey.pem" ] || exit 0

CERTNAME=$(cat "$ARCHIVE/DEFAULT")

LOCAL_FP=$(openssl x509 -in "$UPLOAD_DIR/fullchain.pem" -noout -fingerprint -sha256 2>/dev/null | cut -d= -f2)
REMOTE_FP=$(openssl x509 -in "$ARCHIVE/$CERTNAME/fullchain.pem" -noout -fingerprint -sha256 2>/dev/null | cut -d= -f2)

if [ -z "$REMOTE_FP" ] || [ "$LOCAL_FP" != "$REMOTE_FP" ]; then
    echo "$(date): Certificate changed, applying..."
    cp "$UPLOAD_DIR/fullchain.pem" "$ARCHIVE/$CERTNAME/fullchain.pem"
    cp "$UPLOAD_DIR/privkey.pem" "$ARCHIVE/$CERTNAME/privkey.pem"
    chmod 600 "$ARCHIVE/$CERTNAME/privkey.pem"
    /usr/syno/bin/synosystemctl restart nginx
    rm -f "$UPLOAD_DIR/fullchain.pem" "$UPLOAD_DIR/privkey.pem"
    echo "$(date): Certificate applied, nginx restarted."
fi
```

Click **OK** to save. Click **Run** to test manually.

## How It Works

1. Every night at 05:00, the K8s CronJob copies `tls.crt` and `tls.key` from the `crazyzone-be-tls` secret to the NFS mount as `fullchain.pem` and `privkey.pem`
2. Every 5 minutes, the NAS Task Scheduler checks if those files exist
3. If they do, it compares the fingerprint of the uploaded cert with the currently active cert on the NAS
4. If different, it copies them to the certificate archive, restarts nginx, and cleans up the upload directory
5. If the certs match, it does nothing

## Testing

```bash
# Trigger the K8s CronJob manually
kubectl create job --from=cronjob/sync-synology sync-synology-test -n operations

# Check the NAS side (the task should pick it up within 5 minutes)
# Or manually run the task from DSM Task Scheduler
```

## Reinstalling / Migrating

If you reinstall the NAS or use a different device:

1. Create the NFS export at `/volume1/docker-storage/cert`
2. Create the DSM Task Scheduler task with the script above
3. Ensure the NFS server hostname in `storage-synology-cert.yaml` matches your NAS (currently `nas.crazyzone.be`)
4. The K8s side will work automatically once ArgoCD syncs
