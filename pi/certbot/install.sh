#!/bin/bash

install () {
    sudo apt-get install -y certbot
    sudo apt-get install -y python3-certbot-nginx
}

configure_tuerto_certs () {
    # Get LetsEncrypt certificates.
    # NOTE!!!! REQUIRES forwarding port 80 so challenges work.
    sudo certbot --nginx \
        -d tuerto.net \
        -d www.tuerto.net \
        -d seafile.tuerto.net \
        -d nc.tuerto.net \
        -d photoprism.tuerto.net \
        -d www.photoprism.tuerto.net \
        -d jellyfin.tuerto.net \
        -d www.jellyfin.tuerto.net \
        -d www.seafile.tuerto.net \
        -d www.nc.tuerto.net \
        -d www.pihole.tuerto.net \
        -d pihole.tuerto.net \
        -d www.mealie.tuerto.net \
        -d mealie.tuerto.net \
        -d www.paperless.tuerto.net \
        -d paperless.tuerto.net \
        -d www.readdeck.tuerto.net \
        -d readdeck.tuerto.net \
        -d www.cerca.tuerto.net \
        -d cerca.tuerto.net \
        -d forgejo.tuerto.net \
        -d www.forgejo.tuerto.net
}

renew_certs () {
    sudo certbot renew
}
