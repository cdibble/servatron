#!/bin/bash
set -a
source "$(dirname "$0")/.env"
set +a
: "${ZAPUSER:?ZAPUSER must be set in .env}"
: "${ZAPPW:?ZAPPW must be set in .env}"
docker run -d --name zap2xml -v /xmltvdata:/data --restart "unless-stopped" -e USERNAME=$ZAPUSER -e PASSWORD=$ZAPPW -e OPT_ARGS="-I -D -Z 92103" -e XMLTV_FILENAME=xmltv.xml shuaiscott/zap2xml
