import * as THREE from 'three';

function classifyWaypoint(prevPoint, currentPoint, nextPoint) {
  const dirA = new THREE.Vector3().subVectors(currentPoint, prevPoint).setY(0).normalize();
  const dirB = new THREE.Vector3().subVectors(nextPoint, currentPoint).setY(0).normalize();
  const angle = dirA.angleTo(dirB);
  return angle > THREE.MathUtils.degToRad(30) ? 'turn' : 'straight';
}

export class RoadNetwork {
  constructor() {
    this.routes = [];
    this.routeMap = new Map();
    this.intersections = [];
    this.stopLines = [];
    this.crosswalks = [];
  }

  addRoute(route) {
    this.routes.push(route);
    this.routeMap.set(route.id, route);
  }

  addLoopRoute(id, points, trafficLights = []) {
    return this.addPathRoute(id, points, trafficLights, true);
  }

  addPathRoute(id, points, trafficLights = [], loop = false) {
    const waypoints = points.map((point, index) => {
      const prev = points[Math.max(0, index - 1)] ?? point;
      const next = points[Math.min(points.length - 1, index + 1)] ?? point;
      const incomingAxis = Math.abs(point.x - prev.x) >= Math.abs(point.z - prev.z) ? 'EW' : 'NS';
      const matchingLights = trafficLights.filter((light) => (
        (!light.axis || light.axis === incomingAxis) && light.position.distanceTo(point) < 7.5
      ));
      const nearestLight = matchingLights.sort(
        (a, b) => a.position.distanceToSquared(point) - b.position.distanceToSquared(point)
      )[0];
      const type = point.userData?.type ?? classifyWaypoint(prev, point, next);
      const waypoint = {
        x: point.x,
        y: point.y,
        z: point.z,
        type: nearestLight ? 'intersection' : type,
        stopLineDistance: nearestLight ? 4.8 : 0
      };

      if (nearestLight) {
        waypoint.trafficLightId = nearestLight.id;
      }

      return waypoint;
    });

    const route = { id, laneOffset: 0, waypoints, loop };
    this.addRoute(route);
    return route;
  }

  getRoute(id) {
    return this.routeMap.get(id) ?? null;
  }

  getRandomRoute(excludeId = null) {
    const candidates = this.routes.filter((route) => route.id !== excludeId);
    if (!candidates.length) return this.routes[0] ?? null;
    return candidates[Math.floor(Math.random() * candidates.length)];
  }

  buildDebugGeometry(scene) {
    const group = new THREE.Group();
    group.visible = false;

    for (const route of this.routes) {
      const points = route.waypoints.map((waypoint) => new THREE.Vector3(waypoint.x, 0.15, waypoint.z));
      const LineType = route.loop ? THREE.LineLoop : THREE.Line;
      const line = new LineType(
        new THREE.BufferGeometry().setFromPoints(points),
        new THREE.LineBasicMaterial({ color: 0x52c8ff, transparent: true, opacity: 0.55 })
      );
      group.add(line);

      route.waypoints.forEach((waypoint) => {
        const marker = new THREE.Mesh(
          new THREE.SphereGeometry(0.35, 10, 10),
          new THREE.MeshBasicMaterial({
            color: waypoint.type === 'intersection' ? 0xffd25f : waypoint.type === 'turn' ? 0xff7e6d : 0x7effab
          })
        );
        marker.position.set(waypoint.x, 0.3, waypoint.z);
        group.add(marker);
      });
    }

    scene.add(group);
    return group;
  }
}
