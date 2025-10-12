import os
import subprocess
import argparse
from collections import defaultdict

# ========================================================================================
# Script: terraform.py
# Purpose: Provides a wrapper around terraform's commands into a "pipeline" of sorts.
# Usage:
#     python terraform.py 
#     python terraform.py plan-only
#     python terraform.py destroy
# ========================================================================================

parser = argparse.ArgumentParser(description="This script is used to run Terraform from init to apply, loading in environment vars for secrets.", epilog="Happy Terraforming! :)")
subparsers = parser.add_subparsers(dest="subcommand")

terraform_outputs = ""

# Plan only subcommand
plan_only_parser = subparsers.add_parser("plan-only", help="plan-only help")
plan_only_parser.add_argument("-p", "--plan-only", help="plan-only mode", default=False, choices=[True,False], type=bool)

# Destroy subcommand
destroy_parser = subparsers.add_parser("destroy", help="plan only help")
destroy_parser.add_argument("-d", "--destroy", help="destroy mode", default=False, choices=[True,False], type=bool)

args = parser.parse_args()
print(args)

print('\033[33m--- Terraform script ---\n\033[0m')
print('\033[33mExporting environment variables from ".env"...\033[0m')

# Confirm that the terraform directory exists
terraform_directory = "../terraform"
if not os.path.exists(terraform_directory):
    print(f'\033[31mCould not find the terraform directory at {terraform_directory}\033[0m')
    exit(1)

# Confirm that the .env file exists
env_file_path = terraform_directory + "/.env"
if not os.path.exists(env_file_path):
    print(f'\033[31mCould not find the .env file at {env_file_path}\033[0m')
    exit(1)

# Load the environment variables into memory
environment_variables = defaultdict(str)
env_file = open(env_file_path, mode='r')
for line in env_file.readlines():
    environment_variables[line.split('=')[0].strip().strip('"')] = line.split('=')[1].strip().strip('"')

# Set the environment variables
for key, value in environment_variables.items():
    os.environ[key] = value
    
if args.subcommand == "plan-only":
    print('\033[33mInitialising Terraform directory...\033[0m')
    subprocess.run(["terraform", "init", "-input=false"], check=True)

    print('\033[33m\nRunning Terraform Plan...\033[0m')
    subprocess.run(["terraform", "plan", "-input=false", "-var-file=proxmox.tfvars", "-out=tfplan"], check=True)
    
elif args.subcommand == "destroy":
     print('\033[33m\nWould you like to proceed with a Terraform Destroy? [Y/N] ...\033[0m')
     terraform_destroy = input()
    
     if terraform_destroy.lower() in ["yes", "y"]:
        print('\033[33m\nRunning Terraform Destroy...\033[0m')
        subprocess.run(["terraform", "destroy", "-var-file=proxmox.tfvars"], check=True)
     elif terraform_destroy.lower() in ["no", "n"]:
        print('\033[33mExiting Program.\033[0m')
     else:
        print(f'\033[31mUnrecognised option {terraform_destroy} should be one of Y/N.\033[0m')

else:
    print('\033[33mInitialising Terraform directory...\033[0m')
    subprocess.run(["terraform", "init", "-input=false"], check=True)

    print('\033[33m\nRunning Terraform Plan...\033[0m')
    plan_result = subprocess.run(["terraform", "plan", "-input=false", "-var-file=proxmox.tfvars", "-out=tfplan"], check=True, capture_output=True, text=True)
    
    if "no changes are needed" in plan_result.stdout:
        print('\033[33m\nNo changes found, exiting...\033[0m')
        exit(0)
    
    print('\033[33m\nWould you like to process with a Terraform Apply? [Y/N] ...\033[0m')
    terraform_apply = input()

    if terraform_apply.lower() in ["yes", "y"]:
        print('\033[33m\nRunning Terraform Apply...\033[0m')
        subprocess.run(["terraform", "apply", "-input=false", "tfplan"], check=True)
    elif terraform_apply.lower() in ["no", "n"]:
        print('\033[33mExiting Program.\033[0m')
    else:
        print(f'\033[31mUnrecognised option {terraform_apply} should be one of Y/N.\033[0m')