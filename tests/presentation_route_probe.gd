extends SceneTree

const Router = preload("res://scripts/presentation/presentation_router.gd")

const ROUTES := [
	"tab:explore", "tab:library", "tab:studio", "tab:wallet", "tab:profile",
	"publish_story", "edit_story:story-1", "write_chapter:story-1",
	"comic:upload:story-1:1", "translator_center:overview:project-1",
	"creator_translation", "translator_portal:workspace:project-1",
	"review_center:en", "story_staking", "report_center", "assessment:vi",
	"exam:vi", "translator_cert:en", "moderator_cert:en",
	"reviewer_cert:en", "settings", "search:inkbay",
	"search:", "review_center:", "translator_cert:", "moderator_cert:",
	"reviewer_cert:", "assessment:", "exam:",
	"story:story-1:vi", "comic_reader:story-1:1", "reader:story-1:1"
]

var failures := 0


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	for profile in [Router.DESKTOP, Router.MOBILE]:
		for route_key in ROUTES:
			var view := Control.new()
			_expect(Router.supports_route(route_key), "%s route is registered: %s" % [profile, route_key])
			_expect(Router.bind_view(route_key, profile, view), "%s route binds: %s" % [profile, route_key])
			_expect(
				str(view.get_meta("presentation_profile", "")) == profile
				and str(view.get_meta("presentation_route", "")) == route_key,
				"%s route metadata is assigned: %s" % [profile, route_key]
			)
			view.free()
	_expect(not Router.supports_route("unregistered:route"), "unknown route is rejected")
	print("PRESENTATION_ROUTE_PROBE routes=%d profiles=2 failures=%d" % [ROUTES.size(), failures])
	quit(1 if failures > 0 else 0)


func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	failures += 1
	push_error("PRESENTATION_ROUTE_FAIL " + message)
