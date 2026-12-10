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

configure_nginx () {
    sudo cp ./snippets/*.conf /etc/nginx/snippets/
    sudo cp ./conf.d/*.conf /etc/nginx/conf.d/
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
