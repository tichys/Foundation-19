// Stuff that is relatively "core" and is used in other defines/helpers

/// Stringifies whatever you put into it.
#define STRINGIFY(argument) #argument

/// Until a condition is true, sleep
#define UNTIL(X) while(!(X)) stoplag()

/// Sleep if we haven't been deleted
/// Otherwise, return
#define SLEEP_NOT_DEL(time) \
	if(QDELETED(src)) { \
		return; \
	} \
	sleep(time);

// the cached instance of decl type D; same result as decls_repository.get_decl(D)~
// reads the cache directly and only calls get_decl() on a miss so hot lookups skip a proc call~
// D is read twice on a miss; pass a plain var or path and never pick() or anything with side effects~
#define GET_DECL(D) (decls_repository.fetched_decls[D] || decls_repository.get_decl(D))

// decl_flags bit; every subtype of the decl that sets it needs its own uid; the decl uid unit test enforces it~
#define DECL_FLAG_MANDATORY_UID (1<<0)
