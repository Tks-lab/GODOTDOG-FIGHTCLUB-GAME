class_name StaffCatalog
extends RefCounted
## Everyone who works in the kennel yard, left to right.

const STAFF_PATHS: Array[String] = [
	"res://data/staff/doc.tres",
	"res://data/staff/cook.tres",
	"res://data/staff/coach.tres",
]


static func all() -> Array[StaffData]:
	var staff: Array[StaffData] = []
	for path: String in STAFF_PATHS:
		var member: StaffData = load(path) as StaffData
		if member == null:
			push_error("Staff missing or not a StaffData: %s" % path)
			continue
		staff.append(member)
	return staff


static func by_role(role: StaffData.Role) -> StaffData:
	for member: StaffData in all():
		if member.role == role:
			return member
	return null
