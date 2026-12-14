#include "mover.h"

#include <godot_cpp/classes/engine.hpp>
#include <godot_cpp/core/class_db.hpp>
#include <godot_cpp/core/math.hpp>
#include <godot_cpp/variant/vector3.hpp>

using namespace godot;

void Mover::_bind_methods() {
	ClassDB::bind_method(D_METHOD("set_speed", "speed"), &Mover::set_speed);
	ClassDB::bind_method(D_METHOD("get_speed"), &Mover::get_speed);
	ClassDB::bind_method(D_METHOD("set_radius", "radius"), &Mover::set_radius);
	ClassDB::bind_method(D_METHOD("get_radius"), &Mover::get_radius);

	ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "speed"), "set_speed", "get_speed");
	ADD_PROPERTY(PropertyInfo(Variant::FLOAT, "radius"), "set_radius", "get_radius");
}

void Mover::set_speed(double p_speed) { speed = p_speed; }
double Mover::get_speed() const { return speed; }
void Mover::set_radius(double p_radius) { radius = p_radius; }
double Mover::get_radius() const { return radius; }

void Mover::_process(double p_delta) {
	if (Engine::get_singleton()->is_editor_hint()) {
		return;
	}
	t += p_delta * speed;
	set_position(Vector3(Math::cos(t) * radius, 0.5, Math::sin(t) * radius));
	rotate_y(p_delta * 2.0);
}
