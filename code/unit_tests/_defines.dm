#define MAX_UNIT_TEST_RUN_TIME (2 MINUTES)

#define TEST_ASSERT(assertion, reason) if(!(assertion)) { fail("Assertion failed: [reason || "No reason"]"); return 1 }
#define TEST_ASSERT_EQUAL(a, b, message) do { var/lhs = ##a; var/rhs = ##b; if(lhs != rhs) { fail("Expected [isnull(lhs) ? "null" : lhs] to be equal to [isnull(rhs) ? "null" : rhs].[message ? " [message]" : ""]"); return 1 } } while(FALSE)
#define TEST_ASSERT_NOTEQUAL(a, b, message) do { var/lhs = ##a; var/rhs = ##b; if(lhs == rhs) { fail("Expected [isnull(lhs) ? "null" : lhs] to not be equal to [isnull(rhs) ? "null" : rhs].[message ? " [message]" : ""]"); return 1 } } while(FALSE)
