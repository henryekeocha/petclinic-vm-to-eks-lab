#!/bin/bash
# Creates the petclinic database and the app user with the password from SSM.
# The services create the tables and sample data themselves on first start.
set -euo pipefail
source /etc/petclinic/lab.env
PW=$(aws ssm get-parameter --name "${SSM_PREFIX}/db/password" --with-decryption --query Parameter.Value --output text)

mysql -uroot <<SQL
CREATE DATABASE IF NOT EXISTS petclinic;
-- '%' = from any IP; the security group allows only the app VMs.
CREATE USER IF NOT EXISTS 'petclinic'@'%' IDENTIFIED BY '${PW}';
GRANT ALL PRIVILEGES ON petclinic.* TO 'petclinic'@'%';
-- Give root a password too (initialize-insecure left it empty).
ALTER USER 'root'@'localhost' IDENTIFIED BY '${PW}';
FLUSH PRIVILEGES;
SQL
