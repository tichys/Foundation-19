/datum/unit_test/mentor_ranks
	name = "MENTOR: rank parsing and permissions"

/datum/unit_test/mentor_ranks/start_test()
	TEST_ASSERT_EQUAL(parse_mentor_rank("Trial Mentor"), MENTOR_RANK_TRIAL, "Trial Mentor string should parse.")
	TEST_ASSERT_EQUAL(parse_mentor_rank("Mentor"), MENTOR_RANK_MENTOR, "Mentor string should parse.")
	TEST_ASSERT_EQUAL(parse_mentor_rank("SeniorMentor"), MENTOR_RANK_SENIOR, "SeniorMentor string should parse.")
	TEST_ASSERT_EQUAL(parse_mentor_rank("HeadMentor"), MENTOR_RANK_HEAD, "HeadMentor string should parse.")
	TEST_ASSERT_EQUAL(parse_mentor_rank(3), MENTOR_RANK_SENIOR, "Numeric rank should parse.")
	var/senior_perms = mentor_permissions_for_rank(MENTOR_RANK_SENIOR)
	var/head_perms = mentor_permissions_for_rank(MENTOR_RANK_HEAD)
	TEST_ASSERT((senior_perms & MENTOR_PERM_VIEW_AUDIT) != 0, "Senior Mentor should have audit access.")
	TEST_ASSERT((senior_perms & MENTOR_PERM_MANAGE_ROSTER) == 0, "Senior Mentor should not manage the roster.")
	TEST_ASSERT((head_perms & MENTOR_PERM_MANAGE_ROSTER) != 0, "Head Mentor should manage the roster.")
	TEST_ASSERT((head_perms & MENTOR_PERM_FULL_AUDIT) != 0, "Head Mentor should have full audit access.")
	pass("Mentor rank parsing and permissions work.")
	return 1

/datum/unit_test/mentor_records
	name = "MENTOR: record serialization and trial eligibility"

/datum/unit_test/mentor_records/start_test()
	var/datum/mentor_record/R = new("test_mentor", MENTOR_RANK_TRIAL)
	TEST_ASSERT_EQUAL(R.ckey, "testmentor", "Record ckey should normalize.")
	TEST_ASSERT(!R.is_trial_eligible(), "Fresh Trial Mentor should not yet be eligible.")
	R.trial_started_at = world.realtime - 14 DAYS
	R.requests_handled = 10
	TEST_ASSERT(R.is_trial_eligible(), "Trial Mentor should be eligible after 14 days and 10 interactions.")
	R.requests_handled = 9
	TEST_ASSERT(!R.is_trial_eligible(), "Trial Mentor needs all 10 interactions.")
	R.rank = MENTOR_RANK_SENIOR
	R.requests_handled = 12
	R.replies_sent = 4
	R.notes += list(list("author" = "head", "text" = "Good trial", "time" = "now"))
	var/list/saved = R.save_data()
	var/datum/mentor_record/R2 = new("test_mentor")
	R2.load_from(saved)
	TEST_ASSERT_EQUAL(R2.rank, MENTOR_RANK_SENIOR, "Rank should survive serialization.")
	TEST_ASSERT_EQUAL(R2.requests_handled, 12, "Interaction count should survive serialization.")
	TEST_ASSERT_EQUAL(R2.replies_sent, 4, "Reply count should survive serialization.")
	TEST_ASSERT_EQUAL(length(R2.notes), 1, "Notes should survive serialization.")
	pass("Mentor records serialize and evaluate trial eligibility correctly.")
	return 1

/datum/unit_test/mentor_roster_ops
	name = "MENTOR: roster add, promote, remove, and persistence"

/datum/unit_test/mentor_roster_ops/start_test()
	TEST_ASSERT(SSmentor, "Mentor subsystem is missing.")
	var/datum/mentor_record/R = SSmentor.add_mentor("unitmentor", MENTOR_RANK_TRIAL, "unit")
	TEST_ASSERT(R, "add_mentor should create a record.")
	TEST_ASSERT_EQUAL(R.rank, MENTOR_RANK_TRIAL, "New roster entry should start at the requested rank.")
	TEST_ASSERT(SSmentor.get_active_record("unitmentor"), "Active record lookup should find the new mentor.")
	TEST_ASSERT(SSmentor.set_mentor_rank("unitmentor", MENTOR_RANK_MENTOR, "unit"), "set_mentor_rank should promote the mentor.")
	TEST_ASSERT_EQUAL(R.rank, MENTOR_RANK_MENTOR, "Record rank should update after promotion.")
	TEST_ASSERT(SSmentor.remove_mentor("unitmentor", "unit"), "remove_mentor should remove the mentor.")
	TEST_ASSERT(!R.active, "Removed record should be inactive.")
	TEST_ASSERT(fexists("data/mentor_roster.json"), "Roster JSON should be written on roster changes.")
	TEST_ASSERT(fexists("data/mentor_audit.json"), "Audit JSON should be written on roster changes.")
	SSmentor.mentor_records -= "unitmentor"
	SSmentor.mentor_audit.Cut()
	SSmentor.dirty = FALSE
	fdel(file("data/mentor_roster.json"))
	fdel(file("data/mentor_audit.json"))
	pass("Mentor roster operations and JSON persistence work.")
	return 1

/datum/unit_test/mentor_requests
	name = "MENTOR: request message lifecycle"

/datum/unit_test/mentor_requests/start_test()
	var/datum/mentor_request/request = new(1, "asker", "Asker", "How do I use this?")
	TEST_ASSERT_EQUAL(request.owner_ckey, "asker", "Request owner ckey should normalize.")
	TEST_ASSERT_EQUAL(length(request.messages), 1, "New request should contain its opening message.")
	request.add_message("mentor1", "Try the guide.", TRUE)
	TEST_ASSERT_EQUAL(length(request.messages), 2, "Request should accept mentor replies.")
	request.status = "closed"
	var/list/ui = request.get_ui_data()
	TEST_ASSERT_EQUAL(ui["status"], "closed", "UI data should report request status.")
	var/datum/mentor_request/live_request = SSmentor.submit_request("asker2", "Asker2", "Need help")
	TEST_ASSERT(live_request, "Submitting a request should create one.")
	var/live_id = live_request.id
	TEST_ASSERT(SSmentor.close_request(live_id, "unit"), "Closing a request should succeed.")
	TEST_ASSERT(isnull(SSmentor.get_request_by_id(live_id)), "Closed request should leave the active queue.")
	TEST_ASSERT_EQUAL(length(SSmentor.get_requests_for_owner("asker2")), 1, "Asker should retain the closed request in their history.")
	SSmentor.closed_requests.Cut()
	SSmentor.mentor_audit.Cut()
	SSmentor.dirty = FALSE
	fdel(file("data/mentor_audit.json"))
	pass("Mentor request lifecycle works.")
	return 1
