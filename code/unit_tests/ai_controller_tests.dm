/datum/bt_node/test_constant
	var/value = BT_SUCCESS

/datum/bt_node/test_constant/tick(datum/ai_controller/controller)
	return value

/datum/unit_test/ai_behavior_tree
	name = "AI Controller - behavior tree status propagation"

/datum/unit_test/ai_behavior_tree/start_test()
	var/datum/bt_node/sequence/seq = new
	seq.add_child(new /datum/bt_node/test_constant)
	seq.add_child(new /datum/bt_node/test_constant)
	if(seq.tick(null) != BT_SUCCESS)
		fail("Sequence of successes should return BT_SUCCESS")
		return 1
	var/datum/bt_node/test_constant/failing = new
	failing.value = BT_FAILURE
	seq.add_child(failing)
	if(seq.tick(null) != BT_FAILURE)
		fail("Sequence with a failing child should return BT_FAILURE")
		return 1

	var/datum/bt_node/selector/sel = new
	var/datum/bt_node/test_constant/failing_first = new
	failing_first.value = BT_FAILURE
	sel.add_child(failing_first)
	sel.add_child(new /datum/bt_node/test_constant)
	if(sel.tick(null) != BT_SUCCESS)
		fail("Selector should return success when a later child succeeds")
		return 1

	var/datum/bt_node/inverter/inv = new
	inv.child = new /datum/bt_node/test_constant
	if(inv.tick(null) != BT_FAILURE)
		fail("Inverter should flip success to failure")
		return 1

	var/datum/bt_node/decorator/succeeder/succ = new
	var/datum/bt_node/test_constant/always_fail = new
	always_fail.value = BT_FAILURE
	succ.child = always_fail
	if(succ.tick(null) != BT_SUCCESS)
		fail("Succeeder should always return BT_SUCCESS")
		return 1

	var/datum/ai_controller/condition_controller = new /datum/ai_controller(null)
	condition_controller.set_blackboard_key("flag", TRUE)
	var/datum/bt_node/decorator/condition/cond = new
	cond.key = "flag"
	cond.child = new /datum/bt_node/test_constant
	if(cond.tick(condition_controller) != BT_SUCCESS)
		fail("Condition should pass through to its child when the key is truthy")
		qdel(condition_controller)
		return 1
	condition_controller.set_blackboard_key("flag", FALSE)
	if(cond.tick(condition_controller) != BT_FAILURE)
		fail("Condition should fail when the key is falsy")
		qdel(condition_controller)
		return 1
	qdel(condition_controller)

	var/datum/bt_node/decorator/repeater/rep = new
	rep.repeats = 2
	rep.child = new /datum/bt_node/test_constant
	if(rep.tick(null) != BT_RUNNING)
		fail("Repeater should return BT_RUNNING until it reaches its repeat count")
		return 1
	if(rep.tick(null) != BT_SUCCESS)
		fail("Repeater should return BT_SUCCESS once it reaches its repeat count")
		return 1

	pass("Behavior tree composites propagate status correctly")
	return 1

/datum/unit_test/ai_controller_blackboard
	name = "AI Controller - blackboard and lifecycle"

/datum/unit_test/ai_controller_blackboard/start_test()
	var/datum/ai_controller/controller = new /datum/ai_controller(null)
	controller.set_blackboard_key("target", 42)
	if(controller.get_blackboard_value("target") != 42)
		fail("Blackboard did not store the value")
		qdel(controller)
		return 1
	if(controller.get_blackboard_value("missing", "default") != "default")
		fail("Blackboard default value was not returned")
		qdel(controller)
		return 1
	controller.clear_blackboard_key("target")
	if(!isnull(controller.get_blackboard_value("target")))
		fail("Blackboard key was not cleared")
		qdel(controller)
		return 1
	controller.process()
	if(!controller.paused)
		fail("Controller without a pawn should pause itself")
		qdel(controller)
		return 1
	qdel(controller)
	pass("AI controller blackboard and lifecycle behave correctly")
	return 1
