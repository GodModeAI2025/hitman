extends Node

signal spell_cast(id)
signal spell_seen(id, witness, trick)
signal spell_heard(witness)
signal npc_suspicion_changed(witness)
signal body_found
signal trace_found(kind)
signal alarm_changed(level)
signal investigation_started
signal investigation_ended(outcome)
signal target_died(method)
signal mission_ended(success)
