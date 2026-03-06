echo "💡 This test will try to inflate and Karpenter scale the nodes"

kubectl apply -f karpenter-test.yaml

echo "🔭 Let's check the pods in default namespace"

kubectl get pods 

sleep 0.3

echo "🖥️ Now Let's check the nodes"

kubectl get nodes

sleep 0.3

echo "🔥 Let's put fire on the playground 🇧🇷, let's scale the inflate pod"

kubectl scale deployment inflate --replicas=10

sleep 1

echo "🎩 Let's watch the magic happen"

end=$((SECONDS+60)) 
while [ $SECONDS -lt $end ]; do
    clear
    kubectl get pods 
    sleep 0.8
    kubectl get nodes
    sleep 0.8
done

echo "✋ Let's stop scaling"

kubectl scale deployment inflate --replicas=0

echo "⬇️ Let's see scalling down"

end=$((SECONDS+60)) 
while [ $SECONDS -lt $end ]; do
    clear
    date
    kubectl get pods -w
    kubectl get nodes -w
    sleep 1
done

kubectl get nodes

echo "🪵 The Karpenter magic!"


