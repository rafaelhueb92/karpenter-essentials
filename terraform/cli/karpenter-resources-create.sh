#! /bin/bash

function eneableKubernetesClusterConnection(){
    aws eks --region $REGION update-kubeconfig --name $CLUSTER_NAME
}

function replaceKarpenterPlaceHolders(){
    # Detect the OS
    local OS_TYPE
    OS_TYPE=$(uname)

    if [ "$OS_TYPE" == "Darwin" ]; then
        # macOS (BSD sed) requires an empty string after -i
        echo "Detected macOS. Using BSD sed syntax..."
        sed -i '' "s|\${CLUSTER_NAME}|$CLUSTER_NAME|g" ./resources/karpenter-node-class.yml
        sed -i '' "s|\${KARPENTER_NODE_ROLE}|$KARPENTER_NODE_ROLE|g" ./resources/karpenter-node-class.yml
    else
        # Linux (GNU sed)
        echo "Detected Linux. Using GNU sed syntax..."
        sed -i "s|\${CLUSTER_NAME}|$CLUSTER_NAME|g" ./resources/karpenter-node-class.yml
        sed -i "s|\${KARPENTER_NODE_ROLE}|$KARPENTER_NODE_ROLE|g" ./resources/karpenter-node-class.yml
    fi
}

function createKarpenterResources(){
    kubectl apply -f ./resources/karpenter-node-class.yml
    kubectl apply -f ./resources/karpenter-node-pool.yml
}

eneableKubernetesClusterConnection

replaceKarpenterPlaceHolders

createKarpenterResources