Environment: ${upper(environment)}
Tier: ${tier}

Servers:
%{ for s in servers ~}
- ${s.name} (${s.size}, port ${s.port})%{ if s.size == "large" } [HIGH CAPACITY]%{ endif }
%{ endfor ~}
