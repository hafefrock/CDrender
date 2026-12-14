#pragma once

#include <godot_cpp/classes/node3d.hpp>

namespace godot {

// Node3D yang bergerak melingkar sambil berputar. Dibuat dengan C++.
class Mover : public Node3D {
	GDCLASS(Mover, Node3D)

private:
	double speed = 1.5;
	double radius = 2.5;
	double t = 0.0;

protected:
	static void _bind_methods();

public:
	void set_speed(double p_speed);
	double get_speed() const;
	void set_radius(double p_radius);
	double get_radius() const;

	void _process(double p_delta) override;
};

} // namespace godot
