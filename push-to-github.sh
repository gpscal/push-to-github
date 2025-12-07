#!/bin/bash
#
#


echo Running git init command
git init 

echo -e "\033[1;31m Attention Please: \033[0m Creating .gitignore file. \033[1;31m Please input/type one of the folder youd like to ignore \033[0m"
read ignore
echo "$ignore" >> .gitignore
echo -e  "\033[1;31m Listing current config in .gitignore files \033[0m"
cat .gitignore

echo -e "\033[1;33m Adding the files to commit with 'git add .' \033[0m"
git add .
sleep 1

echo -e "\033[1;31m Next is commiting, please enter commit message \033[0m"
read cmessage

git commit -m "$cmessage"

echo -e "\033[1;36m Now enter the github URL for your project \033[0m"
read gurl

git remote add origin "$gurl"
sleep 1
git remote -v
echo "Looks good?"
sleep 1

echo "Great, then let's continue with some other things...."

git branch -M main

echo -e "\033[1;36m Finally, the moment of truth \033[0m"
sleep 1
git push -u origin main


