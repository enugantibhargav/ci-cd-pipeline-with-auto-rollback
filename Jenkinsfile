pipeline {
  agent any

  parameters {
    string(name: 'FORCE_HEALTH_FAIL', defaultValue: '0', description: 'Set to 1 to test rollback with a failing release')
  }

  environment {
    REGISTRY = 'ghcr.io'
    IMAGE_NAME = 'owner/repo'
    EC2_HOST = 'EC2_PUBLIC_IP'
    EC2_USER = 'ubuntu'
  }

  stages {
    stage('Checkout') {
      steps {
        checkout scm
      }
    }

    stage('Build Image') {
      steps {
        sh '''
          IMAGE_TAG="${GIT_COMMIT:-$BUILD_NUMBER}"
          IMAGE_URI="$REGISTRY/$IMAGE_NAME:$IMAGE_TAG"
          printf '%s\n' "$IMAGE_URI" > .image_uri
          printf '%s\n' "$IMAGE_TAG" > .image_tag
          docker build -t "$IMAGE_URI" -t "$REGISTRY/$IMAGE_NAME:latest" .
        '''
      }
    }

    stage('Push Image') {
      steps {
        withCredentials([usernamePassword(credentialsId: 'registry-credentials', usernameVariable: 'REGISTRY_USERNAME', passwordVariable: 'REGISTRY_TOKEN')]) {
          sh '''
            echo "$REGISTRY_TOKEN" | docker login "$REGISTRY" -u "$REGISTRY_USERNAME" --password-stdin
            IMAGE_URI="$(cat .image_uri)"
            docker push "$IMAGE_URI"
            docker push "$REGISTRY/$IMAGE_NAME:latest"
          '''
        }
      }
    }

    stage('Deploy to EC2') {
      steps {
        withCredentials([usernamePassword(credentialsId: 'registry-credentials', usernameVariable: 'REGISTRY_USERNAME', passwordVariable: 'REGISTRY_TOKEN')]) {
          sshagent(credentials: ['ec2-ssh-key']) {
            sh '''
              IMAGE_URI="$(cat .image_uri)"
              IMAGE_TAG="$(cat .image_tag)"
              ssh -o StrictHostKeyChecking=no "$EC2_USER@$EC2_HOST" "sudo mkdir -p /opt/cicd-demo/scripts && sudo chown -R $EC2_USER:$EC2_USER /opt/cicd-demo"
              scp -o StrictHostKeyChecking=no scripts/*.sh "$EC2_USER@$EC2_HOST:/opt/cicd-demo/scripts/"
              ssh -o StrictHostKeyChecking=no "$EC2_USER@$EC2_HOST" "chmod +x /opt/cicd-demo/scripts/*.sh"
              ssh -o StrictHostKeyChecking=no "$EC2_USER@$EC2_HOST" "REGISTRY='$REGISTRY' REGISTRY_USERNAME='$REGISTRY_USERNAME' REGISTRY_TOKEN='$REGISTRY_TOKEN' IMAGE='$IMAGE_URI' VERSION='$IMAGE_TAG' FORCE_HEALTH_FAIL='$FORCE_HEALTH_FAIL' /opt/cicd-demo/scripts/deploy.sh"
            '''
          }
        }
      }
    }
  }
}
