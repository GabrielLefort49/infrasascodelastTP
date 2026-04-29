#!/bin/bash -xe
apt update -y
apt install nodejs unzip wget npm mysql-client -y
wget https://aws-tc-largeobjects.s3.us-west-2.amazonaws.com/CUR-TF-200-ACCAP1-1-91571/1-lab-capstone-project-1/code.zip -P /home/ubuntu
cd /home/ubuntu
unzip code.zip -x "resources/codebase_partner/node_modules/*"
cd resources/codebase_partner
npm install
npm install aws aws-sdk

cat > app/config/config.js <<CONFIG
module.exports = {
  APP_DB_HOST: "${db_host}",
  APP_DB_USER: "${db_user}",
  APP_DB_PASSWORD: "${db_password}",
  APP_DB_NAME: "${db_name}"
};
CONFIG

cat > /etc/systemd/system/student-records.service <<SERVICE
[Unit]
Description=Student records web application
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
WorkingDirectory=/home/ubuntu/resources/codebase_partner
Environment=APP_PORT=80
Environment=APP_DB_HOST=${db_host}
Environment=APP_DB_USER=${db_user}
Environment=APP_DB_PASSWORD=${db_password}
Environment=APP_DB_NAME=${db_name}
ExecStart=/usr/bin/node index.js
Restart=always
RestartSec=10

[Install]
WantedBy=multi-user.target
SERVICE

systemctl daemon-reload
systemctl enable student-records
systemctl restart student-records

cat > /tmp/init-students-db.sql <<SQL
CREATE TABLE IF NOT EXISTS students (
  id INT NOT NULL AUTO_INCREMENT,
  name VARCHAR(255),
  address VARCHAR(255),
  city VARCHAR(255),
  state VARCHAR(255),
  email VARCHAR(255),
  phone VARCHAR(255),
  PRIMARY KEY (id)
);
SQL

for i in $(seq 1 30); do
  if mysql -h "${db_host}" -u "${db_user}" -p"${db_password}" "${db_name}" < /tmp/init-students-db.sql; then
    echo "RDS students table initialized"
    exit 0
  fi
  echo "Waiting for RDS MySQL connection attempt $i"
  sleep 10
done

echo "Application started, but RDS initialization did not complete"
