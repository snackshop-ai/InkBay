class_name ProductionDataMigration
extends RefCounted

## One-time purge of locally persisted prototype data before the production
## empty state is loaded. Uploaded covers are user content and are preserved.
const MARKER := "user://production_clean_v3.marker"
const EXACT_FILES := [
	"netchu_save.json",
	"netchu_save.json.bak",
	"netchu_save.json.bak2",
	"leaf_wallet.json",
	"wallet_vault.json",
	"report_center.json",
	"moderator_rank.json",
	"language_assessment.json",
	"language_exam.json",
	"comic_state.json",
	"invite_codes.json",
	"translator_cert_save.json",
	"moderator_cert_save.json",
	"reviewer_cert_save.json",
	"evaluation_cert_save.json",
]
const PREFIXES := [
	"language_exam_",
	"translator_cert_",
	"moderator_cert_",
	"reviewer_cert_",
	"evaluation_cert_",
]

static func run_once() -> void:
	if FileAccess.file_exists(MARKER):
		return
	for filename in DirAccess.get_files_at("user://"):
		var remove_file := filename in EXACT_FILES
		for prefix in PREFIXES:
			if filename.begins_with(prefix):
				remove_file = true
				break
		if remove_file:
			DirAccess.remove_absolute(ProjectSettings.globalize_path("user://" + filename))
	var marker := FileAccess.open(MARKER, FileAccess.WRITE)
	if marker != null:
		marker.store_string("clean-empty-state-v3")
		marker.close()
