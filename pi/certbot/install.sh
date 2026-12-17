#!/bin/bash

CERT_NAME=tuerto.net
WEBROOT=/var/www/letsencrypt
SITES_ENABLED=/etc/nginx/sites-enabled
SITES_PARKED=/etc/nginx/sites-parked

DOMAINS=(
    tuerto.net www.tuerto.net
    seafile.tuerto.net www.seafile.tuerto.net
    nc.tuerto.net www.nc.tuerto.net
    photoprism.tuerto.net www.photoprism.tuerto.net
    jellyfin.tuerto.net www.jellyfin.tuerto.net
    pihole.tuerto.net www.pihole.tuerto.net
    mealie.tuerto.net www.mealie.tuerto.net
    paperless.tuerto.net www.paperless.tuerto.net
    readdeck.tuerto.net www.readdeck.tuerto.net
    cerca.tuerto.net www.cerca.tuerto.net
    vaultwarden.tuerto.net www.vaultwarden.tuerto.net
    forgejo.tuerto.net www.forgejo.tuerto.net
)

install () {
    sudo apt-get install -y certbot python3-certbot-nginx
}

certbot_package_file () {
    python3 - "$1" <<'PY'
import os, sys, importlib
name = sys.argv[1]
candidates = {
    "options-ssl-nginx.conf": ("certbot_nginx", ("_internal/tls_configs", "tls_configs", "")),
    "ssl-dhparams.pem": ("certbot", ("", "_internal")),
}
module, subdirs = candidates[name]
base = os.path.dirname(importlib.import_module(module).__file__)
for sub in subdirs:
    path = os.path.join(base, sub, name)
    if os.path.isfile(path):
        print(path)
        break
PY
}

install_tls_snippets () {
    sudo mkdir -p /etc/letsencrypt
    for name in options-ssl-nginx.conf ssl-dhparams.pem; do
        [[ -f /etc/letsencrypt/${name} ]] && continue
        local src
        src="$(certbot_package_file "${name}")"
        if [[ -n "${src}" ]]; then
            sudo cp "${src}" "/etc/letsencrypt/${name}"
        elif [[ "${name}" == ssl-dhparams.pem ]]; then
            sudo openssl dhparam -out /etc/letsencrypt/ssl-dhparams.pem 2048
        else
            echo "Could not find ${name} in the certbot packages." >&2
            return 1
        fi
    done
}

park_tls_sites () {
    sudo mkdir -p "${SITES_PARKED}"
    for site in "${SITES_ENABLED}"/*; do
        [[ "$(basename "${site}")" == 00-default.conf ]] && continue
        sudo mv "${site}" "${SITES_PARKED}/"
    done
}

unpark_tls_sites () {
    sudo find "${SITES_PARKED}" -mindepth 1 -maxdepth 1 -exec mv -t "${SITES_ENABLED}/" {} +
    sudo rmdir "${SITES_PARKED}"
}

request_cert () {
    local args=()
    for d in "${DOMAINS[@]}"; do args+=(-d "${d}"); done
    sudo certbot certonly --webroot -w "${WEBROOT}" \
        --cert-name "${CERT_NAME}" \
        --deploy-hook "systemctl reload nginx" \
        "$@" "${args[@]}"
}

# Port 80 must be forwarded to this box for the HTTP-01 challenge.
configure_tuerto_certs () {
    sudo mkdir -p "${WEBROOT}"
    install_tls_snippets || return

    if sudo test -d "/etc/letsencrypt/live/${CERT_NAME}"; then
        request_cert "$@"
        return
    fi

    park_tls_sites
    if sudo nginx -t && sudo systemctl restart nginx && request_cert "$@"; then
        unpark_tls_sites
        sudo nginx -t && sudo systemctl reload nginx
    else
        unpark_tls_sites
        return 1
    fi
}

test_certs () {
    configure_tuerto_certs --dry-run
}

test_renewal () {
    sudo certbot renew --dry-run
    systemctl list-timers certbot.timer --no-pager
}

renew_certs () {
    sudo certbot renew
}

"$@"
