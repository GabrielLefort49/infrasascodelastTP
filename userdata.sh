#!/bin/bash
apt update -y
curl -o /tmp/install.sh https://aws-tc-largeobjects.s3.us-west-2.amazonaws.com/CUR-TF-200-ACCAP1-1-91571/1-lab-capstone-project-1/s3/UserdataScript-phase-2.sh
bash /tmp/install.sh
