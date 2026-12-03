#!/bin/bash
set -euo pipefail
#LAYER 1 - Input 
if [ $# -ne 2 ]; then 
	echo "Usage: $0 <Site_name> <web_root>"
	exit 1
fi 
SITE_NAME="$1"
WEB_ROOT="$2"
#Check if neither are empty 
if [ -z "$SITE_NAME" ]; then 
	echo "Site name cannot be empty"
	exit 1
fi
if [ -z "$WEB_ROOT" ]; then 
	echo "Web root cannot be empty"
	exit 1
fi 
# check validity of inputes?
if [[ ! "$SITE_NAME" =~ ^[a-z0-9.-]+$ ]]; then 
	echo "Error: input may only contain lower case letters, numbers, dots and hyphens"
	exit 1
fi

if [[  "$WEB_ROOT" !=  /* ]]; then 
	echo "Web root must be an absolute path"
	exit 1
fi
if [[ "$WEB_ROOT" = "/" ]]; then 
	echo "Web root cannot just be /, enter an absolute path"
	exit 1
fi 
echo "Input validation successful"
#LAYER 2
if [! $EUID = 0 ];then 

