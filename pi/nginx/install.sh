#!/bin/bash

cd "$(dirname "$0")"

install () {
    sudo apt remove -y apache2
    sudo apt install nginx -y
    sudo systemctl start nginx
    sudo systemctl enable nginx
}

rm_defaults () {
    sudo rm -f /etc/nginx/sites-enabled/default
    sudo rm -f /etc/nginx/sites-available/default
}

hide_server_version () {
    local conf=/etc/nginx/nginx.conf
    sudo rm -f /etc/nginx/conf.d/hardening.conf
    sudo sed -i -E 's/^([[:space:]]*)#[[:space:]]*server_tokens off;/\1server_tokens off;/' "${conf}"
    if ! grep -qE '^[[:space:]]*server_tokens off;' "${conf}"; then
        sudo sed -i -E 's/^(http[[:space:]]*\{)/\1\n\tserver_tokens off;/' "${conf}"
    fi
}

configure_nginx () {
    sudo cp ./snippets/*.conf /etc/nginx/snippets/
    hide_server_version
    for file in ./nginx_confs/*; do
        filename=$(basename $file)
        echo $filename
        sudo cp ${file}  /etc/nginx/sites-available/${filename};
        sudo ln -sf /etc/nginx/sites-available/$filename /etc/nginx/sites-enabled/$filename
    done
    # add index file
    sudo cp ./index.html /var/www/html/index.html
    sudo nginx -t && sudo service nginx restart
}

"$@"
