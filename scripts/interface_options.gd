class_name RunnerInterfaceOptions
extends RefCounted

const DARK := {
 "background":"181620", "surface":"27212e", "raised":"332b39", "hover":"493649", "pressed":"5b3d50",
 "text":"f5ebd9", "muted":"cfbec4", "accent":"ffcf8c", "primary":"81374e", "primary_hover":"93405b", "primary_pressed":"64263c", "on_primary":"fff5e5", "border":"ad8d9f", "danger":"f17a96", "success":"a2d999"
}
const LIGHT := {
 "background":"fbf4e6", "surface":"f2e5d0", "raised":"fff9ee", "hover":"e2cbd2", "pressed":"d5b6c3",
 "text":"30232d", "muted":"644b5c", "accent":"744622", "primary":"81374e", "primary_hover":"93405b", "primary_pressed":"64263c", "on_primary":"fff5e5", "border":"816474", "danger":"9a2442", "success":"285b32"
}
var touch_layout := "split"
var theme_mode := "dark"
# 0.72 type system: "pixel" is Jersey 10 (the face passed to font_for) for the
# interface with bundled Lexend for long paragraphs; "readable" is Lexend throughout. Both ship with
# the game, so every device shows the same faces. The former device-font mode
# ("system") is retired once by FONT_REVISION.
const FONT_MODES := ["pixel","readable"]
const FONT_REVISION := 2
const LEXEND := preload("res://assets/Lexend.ttf")
var font_mode := "pixel"
var text_scale := 1.0
var reduced_motion := false
var dark := true
var attract_enabled := true
var colors: Dictionary = DARK
var body_font: Font
var paragraph_font: Font

func load_from(cfg: ConfigFile) -> void:
 attract_enabled=bool(cfg.get_value("prefs","attract_enabled",true))
 touch_layout=str(cfg.get_value("prefs","touch_layout","split"))
 if touch_layout not in ["split","right"]:touch_layout="split"
 theme_mode=str(cfg.get_value("prefs","theme_mode","dark"))
 if theme_mode not in ["dark","light","system"]:theme_mode="dark"
 font_mode=str(cfg.get_value("prefs","font_mode","pixel"))
 # Saves before the revision stored "system" for everyone by default; move them
 # to the new game face once. Later explicit choices are kept.
 if int(cfg.get_value("prefs","font_mode_revision",0))<FONT_REVISION:font_mode="pixel"
 if font_mode not in FONT_MODES:font_mode="pixel"
 text_scale=clampf(float(cfg.get_value("prefs","text_scale",1.0)),1.0,2.0)
 var system_reduces:=DisplayServer.accessibility_should_reduce_animation()
 if OS.has_feature("web"):system_reduces=bool(JavaScriptBridge.eval("matchMedia('(prefers-reduced-motion: reduce)').matches"))
 reduced_motion=bool(cfg.get_value("prefs","reduced_motion",system_reduces))
 resolve_theme()

func save_to(cfg: ConfigFile) -> void:
 # Retire the old preference on the next normal save from either menu.
 if cfg.has_section_key("prefs","campaign_auto_walk"):cfg.erase_section_key("prefs","campaign_auto_walk")
 for key in ["theme_mode","font_mode","text_scale","reduced_motion","touch_layout","attract_enabled"]:cfg.set_value("prefs",key,get(key))
 cfg.set_value("prefs","font_mode_revision",FONT_REVISION)

func system_is_dark() -> bool:
 if OS.has_feature("web"):return bool(JavaScriptBridge.eval("matchMedia('(prefers-color-scheme: dark)').matches"))
 return DisplayServer.is_dark_mode() if DisplayServer.is_dark_mode_supported() else true

func resolve_theme() -> bool:
 var next: bool=theme_mode=="dark" or (theme_mode=="system" and system_is_dark())
 var changed:=next!=dark
 dark=next;colors=DARK if dark else LIGHT
 return changed

## Jersey 10 sets a small em (condensed, short x-height): its sizes are scaled so
## the game face reads as large as Lexend at the same nominal size. The boost
## fades out toward 200% text, where layouts are already at their largest.
const GAME_FACE_SCALE := 1.25

func face_scale(scale: float=-1.) -> float:
 if font_mode!="pixel":return 1.
 var applied:=text_scale if scale<0. else scale
 return lerpf(GAME_FACE_SCALE,1.,clampf(applied-1.,0.,1.))

static func fallback_fonts() -> Array:
 return [preload("res://assets/fonts/NotoSans-Game.ttf"),preload("res://assets/fonts/NotoSansCJK-Game.otf"),preload("res://assets/fonts/Campaign-CJK.otf"),ThemeDB.fallback_font]

## Interface face (titles, buttons, HUD, numbers). Also prepares paragraph_font.
func font_for(pixel_font: Font) -> Font:
 pixel_font.fallbacks=fallback_fonts()
 var face: Font=(pixel_font if font_mode=="pixel" else LEXEND).duplicate()
 face.fallbacks=fallback_fonts()
 body_font=face
 var reading: Font=LEXEND.duplicate()
 reading.fallbacks=fallback_fonts()
 paragraph_font=reading
 return body_font

static func match_ui_font_sampling(font: Font, transform: Transform2D) -> void:
 if not (font is SystemFont or font is FontFile):return
 # The UI's CanvasLayer compensates for the project viewport scale. Default
 # font sampling sees only the latter, producing low-res glyphs on phones.
 # Rasterise at the real on-screen size, also below 1:1 on small phones, so
 # glyph texels map to screen pixels instead of being minified.
 var sampling:=clampf(transform.x.length(),.25,8.)
 if not is_equal_approx(float(font.get("oversampling")),sampling):font.set("oversampling",sampling)

func color(key: String) -> Color:return Color(colors[key])
func authored(value: String,role: String="text") -> Color:
 var original:=Color(value)
 if original.a==0:return original
 var key:=value.left(6).to_lower()
 var target: String=role
 if role=="surface":
  if key in ["ad536e","cb7587","91415e"]:target={"ad536e":"primary","cb7587":"primary_hover","91415e":"primary_pressed"}[key]
  elif key in ["c75772","da8d77"]:target="danger" if key=="c75772" else "accent"
  elif key in ["332738","302437"]:target="raised"
  elif key=="4a3546":target="hover"
  elif key=="654455":target="pressed"
  else:target="surface"
 elif role=="border":target="accent" if key in ["ffe3a6","ecc692","f2b1a6"] else "border"
 else:
  if key in ["f8db96","f3c788","f8d9b1","f2d5a6","ffe1b9","ffe0a3"]:target="accent"
  elif key in ["c6a8a5","d4b6b2","a6b8d1","e6c8b0","eed3b4","a8bcd8","8e9fbb"]:target="muted"
  else:target="text"
 var result:=color(target);result.a=original.a
 return result

func style(surface: String,border: String="border",padding: int=12) -> StyleBoxFlat:
 var box:=StyleBoxFlat.new();box.bg_color=color(surface);box.border_color=color(border);box.set_border_width_all(1);box.set_corner_radius_all(6);box.set_content_margin_all(padding);return box

const MENU_ART := preload("res://assets/interface/lantern-menu.png")
enum Plate { NORMAL, HOVER, PRESSED, PRIMARY, PANEL, PAPER }

func frame(kind: Plate, padding: int=12) -> StyleBoxTexture:
 var box:=StyleBoxTexture.new()
 box.texture=MENU_ART
 box.region_rect=Rect2(64*int(kind),0 if dark else 64,64,64)
 for side in [SIDE_LEFT,SIDE_RIGHT,SIDE_TOP,SIDE_BOTTOM]:
  box.set_texture_margin(side,12.)
 box.set_content_margin_all(padding)
 return box

func menu_panel(padding: int) -> StyleBoxFlat:
 var box:=style("surface","border",padding)
 box.border_color=color("border").lerp(color("surface"),.55)
 box.set_corner_radius_all(8)
 return box

func button_skin(surface: String,padding: int,selected: bool=false) -> StyleBoxFlat:
 var plate:=style(surface,"accent" if selected else "border",padding)
 if selected:
  plate.set_border_width_all(2)
 else:
  plate.border_color=color("border").lerp(color(surface),.58)
 return plate

func primary_button(item: Button, padding: int) -> void:
 for state in ["normal","hover","pressed","hover_pressed"]:
  var surface: String="primary" if state=="normal" else ("primary_hover" if state=="hover" else "primary_pressed")
  item.add_theme_stylebox_override(state,button_skin(surface,padding))
  var ink: String="font_color" if state=="normal" else "font_"+state+"_color"
  item.add_theme_color_override(ink,color("on_primary"))
 item.add_theme_color_override("font_focus_color",color("on_primary"))

func theme(pixel_font: Font) -> Theme:
 var t:=Theme.new();t.default_font=font_for(pixel_font);t.default_font_size=22
 for widget in ["Label","Button","CheckButton","CheckBox","LineEdit","SpinBox","OptionButton","PopupMenu"]:
  for key in ["font_color","font_hover_color","font_focus_color","font_pressed_color"]:t.set_color(key,widget,color("text"))
  t.set_color("font_disabled_color",widget,color("muted"))
 var surfaces:={"normal":"raised","hover":"hover","pressed":"pressed","hover_pressed":"pressed","disabled":"surface"}
 for state in surfaces:
  t.set_stylebox(state,"Button",button_skin(surfaces[state],12))
 var focus:=style("surface","accent")
 focus.bg_color=Color.TRANSPARENT
 focus.set_border_width_all(2)
 focus.set_expand_margin_all(2.)
 t.set_stylebox("focus","Button",focus)
 t.set_stylebox("panel","PanelContainer",menu_panel(12))
 for widget in ["VBoxContainer","HBoxContainer"]:t.set_constant("separation",widget,8 if widget=="VBoxContainer" else 12)
 return t

static func safe_layout(raw: Vector2,window: Rect2i,safe: Rect2i) -> Rect2:
 var area:=window.intersection(safe)
 if window.size.x<=0 or window.size.y<=0 or not area.has_area():return Rect2(Vector2.ZERO,raw)
 var unit:=raw/Vector2(window.size)
 return Rect2(Vector2(area.position-window.position)*unit,Vector2(area.size)*unit)

static func native_safe_layout(raw: Vector2) -> Rect2:
 return safe_layout(raw,Rect2i(DisplayServer.window_get_position(),DisplayServer.window_get_size()),DisplayServer.get_display_safe_area())
