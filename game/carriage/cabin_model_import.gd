# Gives the cabin's Blender models their surface textures at import (card #123).
# A material named "wood__frame" (tools/blender/common.py) keeps the tone the
# .glb gives it and wears assets/graphics/cabin/surface_wood.png over it, with
# hard pixels like the floor's. Set as the import script of the cabin's models
# that wear one, and of the carriage outside.
#
# Why not the texture inside the .glb: Godot extracts it to a file whose import
# settings it owns, with mipmaps that blur the grain, once for each model (see
# tools/blender/LEIAME.md, the carriage outside). And not a .tres for each
# material: they are fourteen, and the tone would leave the Blender script.
@tool
extends EditorScenePostImport

const SURFACE := "res://assets/graphics/cabin/surface_%s.png"
const MARK := "__"


func _post_import(scene: Node) -> Object:
	for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
		var mesh := (node as MeshInstance3D).mesh
		for i: int in mesh.get_surface_count():
			var material := mesh.surface_get_material(i) as BaseMaterial3D
			if material == null or not material.resource_name.contains(MARK):
				continue
			var path := SURFACE % material.resource_name.get_slice(MARK, 0)
			var texture := load(path) as Texture2D
			if texture == null:
				push_error("%s: no surface at %s" % [material.resource_name, path])
				continue
			material.albedo_texture = texture
			material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	return scene
