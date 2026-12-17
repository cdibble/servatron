#!/bin/bash

CERT_NAME=tuerto.net
DOMAINS=(tuerto.net '*.tuerto.net')
CLOUDFLARE_INI=/etc/letsencrypt/cloudflare.ini

install () {
    sudo apt-get install -y certbot python3-certbot-nginx python3-certbot-dns-cloudflare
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

# Token needs Zone > DNS > Edit on tuerto.net. Pass CLOUDFLARE_API_TOKEN or enter it when prompted.
install_cloudflare_credentials () {
    if sudo test -f "${CLOUDFLARE_INI}" && [[ -z "${CLOUDFLARE_API_TOKEN}" ]]; then
        return
    fi
    local token="${CLOUDFLARE_API_TOKEN}"
    if [[ -z "${token}" ]]; then
        read -rsp "Cloudflare API token: " token
        echo
    fi
    [[ -n "${token}" ]] || return 1
    sudo mkdir -p /etc/letsencrypt
    sudo install -m 600 /dev/null "${CLOUDFLARE_INI}"
    echo "dns_cloudflare_api_token = ${token}" | sudo tee "${CLOUDFLARE_INI}" >/dev/null
}

configure_tuerto_certs () {
    install_tls_snippets || return
    install_cloudflare_credentials || return

    local args=()
    for d in "${DOMAINS[@]}"; do args+=(-d "${d}"); done
    sudo certbot certonly \
        --dns-cloudflare \
        --dns-cloudflare-credentials "${CLOUDFLARE_INI}" \
        --dns-cloudflare-propagation-seconds 30 \
        --cert-name "${CERT_NAME}" \
        --deploy-hook "systemctl reload-or-restart nginx" \
        "$@" "${args[@]}" || return

    sudo nginx -t && sudo systemctl reload-or-restart nginx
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
