/datum/cell_tracker
	var/list/datum/spatial_grid_cell/member_cells = list()
	var/inner_window_x_radius
	var/inner_window_y_radius
	var/outer_window_x_radius
	var/outer_window_y_radius

/datum/cell_tracker/New(width, height, inner_outer_ratio)
	set_bounds(width, height, inner_outer_ratio)
	return ..()

/datum/cell_tracker/Destroy(force)
	if(!force)
		stack_trace("Attempted to delete a cell tracker. They don't hold any refs outside of cells, what are you doing")
		return QDEL_HINT_LETMELIVE
	member_cells.Cut()
	return ..()

/datum/cell_tracker/proc/set_bounds(width = 0, height = 0, ratio = 2)
	var/x_radius = CEILING(width, 2)
	var/y_radius = CEILING(height, 2)
	inner_window_x_radius = x_radius
	inner_window_y_radius = y_radius
	outer_window_x_radius = x_radius * ratio
	outer_window_y_radius = y_radius * ratio

/datum/cell_tracker/proc/recalculate_type_members(turf/center, type)
	var/list/new_and_old = recalculate_cells(center)
	var/list/new_members = list()
	var/list/former_members = list()
	switch(type)
		if(SPATIAL_GRID_CONTENTS_TYPE_CLIENTS)
			for(var/datum/spatial_grid_cell/cell in new_and_old[1])
				new_members += cell.client_contents
			for(var/datum/spatial_grid_cell/cell in new_and_old[2])
				former_members += cell.client_contents
		if(SPATIAL_GRID_CONTENTS_TYPE_HEARING)
			for(var/datum/spatial_grid_cell/cell in new_and_old[1])
				new_members += cell.hearing_contents
			for(var/datum/spatial_grid_cell/cell in new_and_old[2])
				former_members += cell.hearing_contents
		if(SPATIAL_GRID_CONTENTS_TYPE_ATMOS)
			for(var/datum/spatial_grid_cell/cell in new_and_old[1])
				new_members += cell.atmos_contents
			for(var/datum/spatial_grid_cell/cell in new_and_old[2])
				former_members += cell.atmos_contents
	return list(new_members, former_members)

/datum/cell_tracker/proc/recalculate_cells(turf/center)
	if(!center)
		stack_trace("/datum/cell_tracker had an invalid location on refresh")
		return list(list(), list())
	var/list/datum/spatial_grid_cell/inner_window = SSspatial_grid.get_cells_in_bounds(center, inner_window_x_radius, inner_window_y_radius)
	var/list/datum/spatial_grid_cell/outer_window = SSspatial_grid.get_cells_in_bounds(center, outer_window_x_radius, outer_window_y_radius)
	var/list/datum/spatial_grid_cell/new_cells = inner_window - member_cells
	var/list/datum/spatial_grid_cell/old_cells = member_cells - outer_window
	member_cells -= old_cells
	member_cells += new_cells
	return list(new_cells, old_cells)
