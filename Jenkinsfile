pipeline {
    agent any

    options {
        disableConcurrentBuilds()
        timestamps()
    }

    parameters {
        choice(
            name: 'ACTION',
            choices: ['init', 'plan', 'apply', 'destroy'],
            description: 'Terraform action to run'
        )
        string(
            name: 'AZURE_LOCATION',
            defaultValue: '',
            description: 'Azure region (required for plan, apply, and destroy)'
        )
        string(
            name: 'RESOURCE_GROUP_NAME',
            defaultValue: '',
            description: 'Resource group name (required for plan, apply, and destroy)'
        )
    }

    environment {
        TF_IN_AUTOMATION = 'true'
        TF_INPUT = '0'
    }

    stages {
        stage('Validate inputs') {
            when {
                expression { params.ACTION != 'init' }
            }
            steps {
                sh '''
                    test -n "$AZURE_LOCATION" || {
                        echo "AZURE_LOCATION is required for ACTION=$ACTION"
                        exit 1
                    }
                    test -n "$RESOURCE_GROUP_NAME" || {
                        echo "RESOURCE_GROUP_NAME is required for ACTION=$ACTION"
                        exit 1
                    }
                '''
            }
        }

        stage('Check formatting') {
            steps {
                sh 'terraform fmt -check -recursive terraform'
            }
        }

        stage('Terraform init') {
            steps {
                sh 'terraform -chdir=terraform init -input=false'
            }
        }

        stage('Validate configuration') {
            when {
                expression { params.ACTION != 'init' }
            }
            steps {
                sh 'terraform -chdir=terraform validate'
            }
        }

        stage('Terraform plan') {
            when {
                anyOf {
                    expression { params.ACTION == 'plan' }
                    expression { params.ACTION == 'apply' }
                    expression { params.ACTION == 'destroy' }
                }
            }
            steps {
                withCredentials([
                    string(credentialsId: 'azure-client-id', variable: 'ARM_CLIENT_ID'),
                    string(credentialsId: 'azure-client-secret', variable: 'ARM_CLIENT_SECRET'),
                    string(credentialsId: 'azure-tenant-id', variable: 'ARM_TENANT_ID'),
                    string(credentialsId: 'azure-subscription-id', variable: 'ARM_SUBSCRIPTION_ID')
                ]) {
                    script {
                        if (params.ACTION == 'destroy') {
                            sh '''
                                terraform -chdir=terraform plan \
                                    -input=false \
                                    -destroy \
                                    -out=tfplan \
                                    -var="location=$AZURE_LOCATION" \
                                    -var="resource_group_name=$RESOURCE_GROUP_NAME"
                            '''
                        } else if (params.ACTION == 'apply') {
                            sh '''
                                terraform -chdir=terraform plan \
                                    -input=false \
                                    -out=tfplan \
                                    -var="location=$AZURE_LOCATION" \
                                    -var="resource_group_name=$RESOURCE_GROUP_NAME"
                            '''
                        } else {
                            sh '''
                                terraform -chdir=terraform plan \
                                    -input=false \
                                    -var="location=$AZURE_LOCATION" \
                                    -var="resource_group_name=$RESOURCE_GROUP_NAME"
                            '''
                        }
                    }
                }
            }
        }

        stage('Approval') {
            when {
                anyOf {
                    expression { params.ACTION == 'apply' }
                    expression { params.ACTION == 'destroy' }
                }
            }
            steps {
                timeout(time: 30, unit: 'MINUTES') {
                    input(
                        message: "Approve Terraform ${params.ACTION} for ${params.RESOURCE_GROUP_NAME} in ${params.AZURE_LOCATION}?",
                        ok: 'Approve',
                        submitter: 'terraform-approvers'
                    )
                }
            }
        }

        stage('Terraform apply or destroy') {
            when {
                anyOf {
                    expression { params.ACTION == 'apply' }
                    expression { params.ACTION == 'destroy' }
                }
            }
            steps {
                withCredentials([
                    string(credentialsId: 'azure-client-id', variable: 'ARM_CLIENT_ID'),
                    string(credentialsId: 'azure-client-secret', variable: 'ARM_CLIENT_SECRET'),
                    string(credentialsId: 'azure-tenant-id', variable: 'ARM_TENANT_ID'),
                    string(credentialsId: 'azure-subscription-id', variable: 'ARM_SUBSCRIPTION_ID')
                ]) {
                    sh 'terraform -chdir=terraform apply -input=false tfplan'
                }
            }
        }
    }

    post {
        success {
            echo "Terraform pipeline completed successfully (ACTION=${params.ACTION})."
        }
        failure {
            echo "Terraform pipeline failed (ACTION=${params.ACTION}); inspect the stage logs above."
        }
        aborted {
            echo "Terraform pipeline was aborted (ACTION=${params.ACTION})."
        }
        always {
            sh 'rm -f terraform/tfplan'
            echo "Final build status: ${currentBuild.currentResult}"
        }
    }
}
