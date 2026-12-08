# Pi Setup

Deploys open-source applications as micoservices using docker.

Using `nginx` as a reverse-proxy, I forward traffic to the local server where it handles TLS (backed by `certbot` managed LetsEncrypt certificates) and routing to whatever applications are up on local ports.

## Installation

Note, these `make` recipes are a work in progress- I'll rebuild with a full pull when I can some day get a second Pi.

1. Flash Raspberry Pi with 64-bit Raspberry Pi OS-Lite
   1. this will run headless, so configure SSH using a secure password or keys, configure wifi (I use an isolated SSID hosting only my Pi).
1. SSH to Pi and update OS
1. Set up Github SSH keys and clone `servatron`, move to `servatron/pi`
1. install `docker`: `make install_docker`
1. install `nginx`: `make install_nginx`
   1. configure `nginx`: `make configue_nginx`
1. install `certbot`: `make install_certbot`
   1. configure certs: `make configure_certbot`
1. start/enable `seafile`: `make start_seafile`
   1. ENV vars:
      1. `SEAFILE_ADMIN_EMAIL`
      1. `SEAFILE_ADMIN_PASSWORD`
      1. `SEAFILE_DB_PASSWORD`: sets the MySQL backend db password
1. start/enable `nextcloud`: `make start_nextcloud`
   1. ENV vars:
      1. `NEXTCLOUD_POSTGRES_PASSWORD`
1. Confirm that local volumes are persisted! Otherwise you'll lose data on reboots


Here is the existing set of images in use on board:
```bash
REPOSITORY              TAG       IMAGE ID       CREATED         SIZE
jellyfin/jellyfin       latest    56e06d5e87ef   6 weeks ago     514MB
cddibble/zap2xml        latest    343ddd83263b   22 months ago   49.6MB
photoprism/photoprism   arm64     19a5d06e00ed   22 months ago   1.73GB
arm64v8/mariadb         10.11     1ba3efd0815f   23 months ago   386MB
jellyfin/jellyfin       <none>    132ebc382c5a   23 months ago   398MB
nextcloud               apache    4f8ef91d8aca   23 months ago   954MB
mariadb                 10.6      3ff898b7e3b5   23 months ago   379MB
redis                   alpine    d196fde608b2   23 months ago   30.4MB
seafileltd/seafile-mc   latest    78259be967c1   24 months ago   1.34GB
postgres                alpine    d9d449b64180   2 years ago     241MB
memcached               1.6.18    6f2575dee31b   2 years ago     83MB
shuaiscott/zap2xml      latest    b8975c4a7b21   3 years ago     45MB
```