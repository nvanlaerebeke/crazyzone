function configure {
    #argocd_install_application "$ROOT/applications/argocd/core/argocd.yaml"
    
    argocd_install_application "$ROOT/applications/argocd/backend-services/postgresql.yaml"
    #argocd_install_application "$ROOT/applications/argocd/backend-services/redis.yaml"

    #argocd_install_application "$ROOT/applications/argocd/cert-manager/cert-manager.yaml"
    #argocd_install_application "$ROOT/applications/argocd/cert-manager/cert-manager-openprovider-webhook.yaml"
    #argocd_install_application "$ROOT/applications/argocd/cert-manager/certificates.yaml"

    #argocd_install_application "$ROOT/applications/argocd/home/autoplayer.yaml"
    #argocd_install_application "$ROOT/applications/argocd/home/crazy-store.yaml"
    #argocd_install_application "$ROOT/applications/argocd/home/dashboard.yaml"
    #argocd_install_application "$ROOT/applications/argocd/home/docs.yaml"
    #argocd_install_application "$ROOT/applications/argocd/home/home-assistant.yaml"
    #argocd_install_application "$ROOT/applications/argocd/home/host.yaml"
    #argocd_install_application "$ROOT/applications/argocd/home/immich.yaml"
    #argocd_install_application "$ROOT/applications/argocd/home/torrent.yaml"

    #argocd_install_application "$ROOT/applications/argocd/jenkins/jenkins.yaml"

    #argocd_install_application "$ROOT/applications/argocd/monitoring/prometheus-json-exporter.yaml"
    #argocd_install_application "$ROOT/applications/argocd/monitoring/prometheus-snmp-exporter.yaml"
    #argocd_install_application "$ROOT/applications/argocd/monitoring/prometheus.yaml"

    #argocd_install_application "$ROOT/applications/argocd/operations/gitea.yaml"
    #argocd_install_application "$ROOT/applications/argocd/operations/reflector.yaml"
    
    #argocd_install_application "$ROOT/applications/argocd/power/home.yaml"
    #argocd_install_application "$ROOT/applications/argocd/power/power-reader.yaml"

    #argocd_install_application "$ROOT/applications/argocd/registry/harbor.yaml"   
}
