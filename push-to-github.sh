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

echo -e "\033[1;35m Next up is adding the files to commit with 'git add .' \033[0m"
git add .

echo -e "\033[1;31m Next is commiting, please enter commit message \033[0m"
read cmessage

git commit -m "$cmessage"




