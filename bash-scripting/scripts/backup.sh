#!/bin/bash
set -euo pipefail
#layer1= create variables for paths 
SOURCE="/home/abraham/devops-learning"
BACKUP_DIR="/home/abraham/backup"
TIME_STAMP="$(date +'%Y-%m-%d-%H-%M-%S')"
LOG_FILE="$BACKUP_DIR/backup.log"
#layer 2= check if paths exist 
if [ ! -d "$SOURCE" ]; then 
	echo "Source folder does not exist"
	exit 1
else 
	echo "Source folder exist" 
fi 
if [ ! -d "$BACKUP_DIR" ]; then 
	echo "Back up directory does not exist"
	echo "Creating backup directory"
	mkdir -p "$BACKUP_DIR"
fi 
#layer 3: zip source folder and save to backup folder 
tar -czf "$BACKUP_DIR/$TIME_STAMP.tar.gz" "$SOURCE" 
#layer 4: create a log file to confirm saved backup
echo "$TIME_STAMP: Backup of $SOURCE saved to $BACKUP_DIR/$TIME_STAMP.tar.gz" >> "$LOG_FILE"
