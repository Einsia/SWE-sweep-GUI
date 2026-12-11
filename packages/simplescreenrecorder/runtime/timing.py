"""Formal task budget and distinct transport/collection deadlines, in seconds."""

MODEL_BUDGET_SECONDS = 21_600
# Guest startup includes the initial isolation gate before the model clock starts.
GUEST_EXEC_TIMEOUT_SECONDS = MODEL_BUDGET_SECONDS + 600
AGENT_TIMEOUT_SECONDS = GUEST_EXEC_TIMEOUT_SECONDS + 1_200
MODEL_STAGE_TIMEOUT_SECONDS = AGENT_TIMEOUT_SECONDS + 1_800
GATE_POLL_SECONDS = 10
BINDING_CACHE_SECONDS = 60
