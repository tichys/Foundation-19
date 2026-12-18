#define SMOOTH_BITMASK (1<<0)
#define SMOOTH_BORDER (1<<1)
#define SMOOTH_QUEUED (1<<2)
#define SMOOTH_OBJ (1<<3)

#define NORTH_JUNCTION NORTH
#define SOUTH_JUNCTION SOUTH
#define EAST_JUNCTION EAST
#define WEST_JUNCTION WEST
#define NORTHEAST_JUNCTION (1<<4)
#define SOUTHEAST_JUNCTION (1<<5)
#define SOUTHWEST_JUNCTION (1<<6)
#define NORTHWEST_JUNCTION (1<<7)

#define QUEUE_SMOOTH(thing_to_queue) if((thing_to_queue).smoothing_flags & SMOOTH_BITMASK) {SSicon_smooth.add_to_queue(thing_to_queue)}
#define QUEUE_SMOOTH_NEIGHBORS(thing_to_queue) for(var/atom/neighbor in orange(1, thing_to_queue)) {QUEUE_SMOOTH(neighbor)}

#define SMOOTH_GROUP_WALLS (1<<0)
#define SMOOTH_GROUP_CLOSED_TURFS (1<<1)
#define SMOOTH_GROUP_WINDOW_FULLTILE (1<<2)
#define SMOOTH_GROUP_AIRLOCK (1<<3)
#define SMOOTH_GROUP_SHUTTERS_BLASTDOORS (1<<4)
#define SMOOTH_GROUP_WALL_FRAME (1<<5)
#define SMOOTH_GROUP_TABLES (1<<6)
#define SMOOTH_GROUP_WOOD_TABLES (1<<7)
#define SMOOTH_GROUP_GLASS_TABLES (1<<8)
