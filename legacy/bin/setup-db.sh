#!/bin/bash
# db VM: MySQL 8.4, the ONLY place the legacy estate keeps state.
set -euxo pipefail
source /etc/petclinic/lab.env

# MySQL's own package repository. Amazon Linux 2023 is EL9-compatible, so we pin the EL9 folder.
rpm --import https://repo.mysql.com/RPM-GPG-KEY-mysql-2023
dnf install -y https://repo.mysql.com/mysql84-community-release-el9.rpm && sed -i 's/\$releasever/9/g' /etc/yum.repos.d/mysql-community*.repo
dnf install -y mysql-community-server

# Listen on the network, not only on localhost (the security group still guards it).
printf '\n[mysqld]\nbind-address=0.0.0.0\n' >> /etc/my.cnf

# Create an empty data folder, then start MySQL.
mysqld --initialize-insecure --user=mysql
systemctl enable --now mysqld

/opt/petclinic/mysql/init-db.sh
