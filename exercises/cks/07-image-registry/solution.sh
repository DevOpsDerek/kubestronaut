# shellcheck shell=bash
kubectl apply -f - <<'YAML'
apiVersion: admissionregistration.k8s.io/v1
kind: ValidatingAdmissionPolicy
metadata: { name: cks-07-registry }
spec:
  failurePolicy: Fail
  matchConstraints:
    resourceRules:
      - { apiGroups: [""], apiVersions: [v1], operations: [CREATE, UPDATE], resources: [pods] }
  validations:
    - expression: >-
        (object.spec.containers + object.spec.?initContainers.orValue([]))
        .all(c, c.image.startsWith('registry.k8s.io/'))
      message: images must come from registry.k8s.io
---
apiVersion: admissionregistration.k8s.io/v1
kind: ValidatingAdmissionPolicyBinding
metadata: { name: cks-07-registry }
spec:
  policyName: cks-07-registry
  validationActions: [Deny]
  matchResources:
    namespaceSelector: { matchLabels: { kubernetes.io/metadata.name: cks-07 } }
YAML
sleep 5
