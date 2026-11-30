FROM osrf/ros:noetic-desktop-full

ENV DEBIAN_FRONTEND=noninteractive
ENV TURTLEBOT3_MODEL=burger

# Install TurtleBot3, SLAM (gmapping), Navigation (move_base), and Gazebo packages
RUN apt-get update && apt-get install -y \
    ros-noetic-turtlebot3 \
    ros-noetic-turtlebot3-msgs \
    ros-noetic-turtlebot3-simulations \
    ros-noetic-turtlebot3-slam \
    ros-noetic-turtlebot3-navigation \
    ros-noetic-slam-gmapping \
    ros-noetic-map-server \
    ros-noetic-dwa-local-planner \
    python3-rosdep \
    && rm -rf /var/lib/apt/lists/*

# Source ROS Noetic automatically in bash
RUN echo "source /opt/ros/noetic/setup.bash" >> /root/.bashrc \
    && echo "export TURTLEBOT3_MODEL=burger" >> /root/.bashrc

WORKDIR /root/catkin_ws
CMD ["bash"]
