# Independent Assignment: ROS 1 & ROS 2 Docker-Based SLAM, Navigation, and Fake Node Simulation

**Reference:** [ROBOTIS TurtleBot3 Simulation Docs](https://docs.robotis.com/docs/systems/turtlebot3/simulation/slam_simulation/)  
**Target Robot:** TurtleBot3 (`burger` / `waffle`)  
**Environments:** ROS 1 Noetic (Docker) & ROS 2 Humble (Docker)

---

## 1. Docker Environment Setup

Both ROS 1 Noetic and ROS 2 Humble are containerized using Docker with X11 forwarding so that Gazebo and RViz GUIs can run cleanly on the host display.

### Host Prerequisites (Linux / WSL2 with X11)
Before starting either container, allow local Docker containers to access the X11 display server:
```bash
xhost +local:docker
```

### Starting ROS 1 Noetic Container
```bash
cd ros1-noetic
docker compose up -d --build
docker exec -it tb3_ros1_noetic bash
```

### Starting ROS 2 Humble Container
```bash
cd ros2-humble
docker compose up -d --build
docker exec -it tb3_ros2_humble bash
```

*(Note: Open additional terminals inside the same running container using `docker exec -it <container_name> bash`.)*

---

## 2. Implementation: Simulation Workflows

### A. Fake Node Simulation (Lightweight RViz Visualization)
The Fake Node simulates TurtleBot3 kinematics in RViz without launching Gazebo's physics engine or sensor plugins.

#### ROS 1 Noetic
```bash
# Terminal 1: Launch Fake Node + RViz
export TURTLEBOT3_MODEL=burger
roslaunch turtlebot3_fake turtlebot3_fake.launch

# Terminal 2: Teleoperation
export TURTLEBOT3_MODEL=burger
roslaunch turtlebot3_teleop turtlebot3_teleop_key.launch
```

#### ROS 2 Humble
```bash
# Terminal 1: Launch Fake Node + RViz
export TURTLEBOT3_MODEL=burger
ros2 launch turtlebot3_fake_node turtlebot3_fake_node.launch.py

# Terminal 2: Teleoperation
export TURTLEBOT3_MODEL=burger
ros2 run turtlebot3_teleop teleop_keyboard
```

**Observation:** The robot model moves in RViz in response to `/cmd_vel` commands, but because no laser scanner (`LDS`) or Gazebo physics is running, Fake Node cannot be used for SLAM or Navigation.

---

### B. SLAM Simulation (Mapping in Gazebo)
SLAM (Simultaneous Localization and Mapping) builds a 2D occupancy grid map of the `turtlebot3_world` environment.

#### ROS 1 Noetic (Gmapping)
```bash
# Terminal 1: Launch Gazebo World
export TURTLEBOT3_MODEL=burger
roslaunch turtlebot3_gazebo turtlebot3_world.launch

# Terminal 2: Launch SLAM (Gmapping) + RViz
export TURTLEBOT3_MODEL=burger
roslaunch turtlebot3_slam turtlebot3_slam.launch slam_methods:=gmapping

# Terminal 3: Teleoperate to explore the map
export TURTLEBOT3_MODEL=burger
roslaunch turtlebot3_teleop turtlebot3_teleop_key.launch

# Terminal 4: Save the generated map
mkdir -p /root/maps
rosrun map_server map_saver -f /root/maps/map_ros1
```

#### ROS 2 Humble (Cartographer)
```bash
# Terminal 1: Launch Gazebo World
export TURTLEBOT3_MODEL=burger
ros2 launch turtlebot3_gazebo turtlebot3_world.launch.py

# Terminal 2: Launch Cartographer SLAM + RViz
export TURTLEBOT3_MODEL=burger
ros2 launch turtlebot3_cartographer cartographer.launch.py use_sim_time:=True

# Terminal 3: Teleoperate to explore the map
export TURTLEBOT3_MODEL=burger
ros2 run turtlebot3_teleop teleop_keyboard

# Terminal 4: Save the generated map
mkdir -p /root/maps
ros2 run nav2_map_server map_saver_cli -f /root/maps/map_ros2
```

---

### C. Navigation Simulation (Autonomous Navigation)
Using the saved map (`.yaml` + `.pgm`), the robot localizes itself via AMCL and plans collision-free paths to a 2D goal.

#### ROS 1 Noetic (`move_base`)
```bash
# Terminal 1: Launch Gazebo World
export TURTLEBOT3_MODEL=burger
roslaunch turtlebot3_gazebo turtlebot3_world.launch

# Terminal 2: Launch Navigation (move_base + AMCL + RViz)
export TURTLEBOT3_MODEL=burger
roslaunch turtlebot3_navigation turtlebot3_navigation.launch map_file:=/root/maps/map_ros1.yaml
```
**In RViz:**
1. Click **2D Pose Estimate** and drag on the map to set the robot's initial pose.
2. Click **2D Nav Goal** and drag to set the target destination.

#### ROS 2 Humble (`Nav2`)
```bash
# Terminal 1: Launch Gazebo World
export TURTLEBOT3_MODEL=burger
ros2 launch turtlebot3_gazebo turtlebot3_world.launch.py

# Terminal 2: Launch Navigation2 (Nav2 + AMCL + RViz)
export TURTLEBOT3_MODEL=burger
ros2 launch turtlebot3_navigation2 navigation2.launch.py use_sim_time:=True map:=/root/maps/map_ros2.yaml
```
**In RViz:**
1. Click **2D Pose Estimate** to initialize AMCL particle cloud.
2. Click **Nav2 Goal** (or **Goal Pose**) to command autonomous navigation.

---

## 3. Comparison: ROS 1 Noetic vs. ROS 2 Humble

| Feature / Aspect | ROS 1 Noetic | ROS 2 Humble |
| :--- | :--- | :--- |
| **Middleware / Communication** | Custom TCPROS/UDPROS with central `roscore` master node | DDS (Data Distribution Service), decentralized discovery (no `roscore`) |
| **Launch System** | XML-based `.launch` files (`roslaunch`) | Python-based `.launch.py` files (`ros2 launch`) |
| **Fake Node Package** | `turtlebot3_fake` (`turtlebot3_fake.launch`) | `turtlebot3_fake_node` (`turtlebot3_fake_node.launch.py`) |
| **Default SLAM Method** | `gmapping` (particle-filter SLAM) | `cartographer` (graph-based SLAM) or `slam_toolbox` |
| **Navigation Stack** | `move_base` (monolithic node with global/local planners, e.g., DWA) | `Nav2` (modular lifecycle-managed servers + Behavior Trees) |
| **Map Saving Command** | `rosrun map_server map_saver -f <path>` | `ros2 run nav2_map_server map_saver_cli -f <path>` |
| **Simulation Time Flag** | Handled automatically by Gazebo `/clock` (`use_sim_time` param) | Explicitly passed as `use_sim_time:=True` in launch arguments |
| **Lifecycle & Reliability** | Nodes start immediately; single point of failure at `roscore` | Managed node lifecycles (configure/activate); resilient peer-to-peer discovery |

---

## 4. Technical Problems & Troubleshooting

1. **GUI (Gazebo / RViz) Fails to Open in Docker (`cannot open display`)**
   - **Cause:** Docker container lacks permission or environment variables to connect to the host X11 server.
   - **Fix:** Run `xhost +local:docker` on the host, pass `-e DISPLAY=$DISPLAY`, `-e QT_X11_NO_MITSHM=1`, and mount `/tmp/.X11-unix:/tmp/.X11-unix:rw` (already configured in `docker-compose.yml`).

2. **Gazebo Black Screen or Immediate Crash (`libGL error` / `VMware` / `llvmpipe`)**
   - **Cause:** Missing or incompatible GPU/OpenGL hardware acceleration inside the container.
   - **Fix:** Uncomment `LIBGL_ALWAYS_SOFTWARE=1` in `docker-compose.yml` to force software rendering.

3. **`TURTLEBOT3_MODEL` Not Set Error**
   - **Cause:** Launch files require `TURTLEBOT3_MODEL` (`burger`, `waffle`, or `waffle_pi`) to load the correct URDF and parameters.
   - **Fix:** Export `TURTLEBOT3_MODEL=burger` in `.bashrc` and `docker-compose.yml`.

4. **TF / Timestamp Desynchronization in ROS 2 (`Message Filter dropping message` / `Extrapolation Error`)**
   - **Cause:** Cartographer or Nav2 using wall-clock time instead of Gazebo's `/clock` topic.
   - **Fix:** Always pass `use_sim_time:=True` when launching `cartographer.launch.py` and `navigation2.launch.py`.

5. **Robot Does Not Move During Navigation**
   - **Cause:** AMCL has not received an initial pose estimate, so the costmap and planner cannot localize the robot.
   - **Fix:** Use **2D Pose Estimate** in RViz to align the laser scan with the map walls before sending a **2D Nav Goal** / **Nav2 Goal**.
