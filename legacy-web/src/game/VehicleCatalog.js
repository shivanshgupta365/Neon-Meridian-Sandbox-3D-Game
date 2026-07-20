const MODEL_YAW_OFFSET = 0;

const CLASS_DYNAMICS = Object.freeze({
  compact: { wheelBase: 2.55, steeringLimit: 1.04, grip: 0.82, handbrakeGrip: 0.48 },
  sport: { wheelBase: 2.62, steeringLimit: 1.12, grip: 0.78, handbrakeGrip: 0.42 },
  suv: { wheelBase: 2.8, steeringLimit: 0.94, grip: 0.88, handbrakeGrip: 0.56 },
  van: { wheelBase: 3.0, steeringLimit: 0.88, grip: 0.9, handbrakeGrip: 0.6 },
  truck: { wheelBase: 3.35, steeringLimit: 0.76, grip: 0.92, handbrakeGrip: 0.68 },
  kart: { wheelBase: 1.7, steeringLimit: 1.24, grip: 0.74, handbrakeGrip: 0.38 },
  utility: { wheelBase: 2.75, steeringLimit: 0.82, grip: 0.91, handbrakeGrip: 0.64 }
});

export const VEHICLE_SPECS = Object.freeze([
  { id: 'vehicle-hatchback', className: 'compact', trafficEligible: true, enterable: true, handling: { accel: 1.0, steer: 1.0 }, scaleTarget: 4.2 },
  { id: 'vehicle-sedan', className: 'compact', trafficEligible: true, enterable: true, handling: { accel: 1.0, steer: 1.0 }, scaleTarget: 4.4 },
  { id: 'vehicle-sedan-sports', className: 'sport', trafficEligible: true, enterable: true, handling: { accel: 1.12, steer: 1.08 }, scaleTarget: 4.5 },
  { id: 'vehicle-suv', className: 'suv', trafficEligible: true, enterable: true, handling: { accel: 0.92, steer: 0.92 }, scaleTarget: 4.8 },
  { id: 'vehicle-suv-luxury', className: 'suv', trafficEligible: true, enterable: true, handling: { accel: 0.95, steer: 0.92 }, scaleTarget: 4.9 },
  { id: 'vehicle-van', className: 'van', trafficEligible: true, enterable: true, handling: { accel: 0.9, steer: 0.86 }, scaleTarget: 5.0 },
  { id: 'vehicle-delivery', className: 'van', trafficEligible: true, enterable: true, handling: { accel: 0.88, steer: 0.82 }, scaleTarget: 5.2 },
  { id: 'vehicle-delivery-flat', className: 'truck', trafficEligible: true, enterable: true, handling: { accel: 0.86, steer: 0.8 }, scaleTarget: 5.4 },
  { id: 'vehicle-taxi', className: 'compact', trafficEligible: true, enterable: true, handling: { accel: 1.0, steer: 1.0 }, scaleTarget: 4.4 },
  { id: 'vehicle-police', className: 'compact', trafficEligible: true, enterable: true, handling: { accel: 1.03, steer: 1.03 }, scaleTarget: 4.5 },
  { id: 'vehicle-ambulance', className: 'truck', trafficEligible: true, enterable: true, handling: { accel: 0.84, steer: 0.78 }, scaleTarget: 5.6 },
  { id: 'vehicle-truck', className: 'truck', trafficEligible: true, enterable: true, handling: { accel: 0.82, steer: 0.76 }, scaleTarget: 5.8 },
  { id: 'vehicle-truck-flat', className: 'truck', trafficEligible: true, enterable: true, handling: { accel: 0.82, steer: 0.76 }, scaleTarget: 5.9 },
  { id: 'vehicle-firetruck', className: 'truck', trafficEligible: true, enterable: true, handling: { accel: 0.78, steer: 0.72 }, scaleTarget: 6.2 },
  { id: 'vehicle-garbage-truck', className: 'truck', trafficEligible: true, enterable: true, handling: { accel: 0.76, steer: 0.7 }, scaleTarget: 6.4 },
  { id: 'vehicle-race', className: 'sport', trafficEligible: true, enterable: true, handling: { accel: 1.2, steer: 1.16 }, scaleTarget: 4.6 },
  { id: 'vehicle-race-future', className: 'sport', trafficEligible: true, enterable: true, handling: { accel: 1.22, steer: 1.18 }, scaleTarget: 4.6 },
  { id: 'vehicle-kart-oobi', className: 'kart', trafficEligible: true, enterable: true, handling: { accel: 1.18, steer: 1.2 }, scaleTarget: 3.2 },
  { id: 'vehicle-kart-oodi', className: 'kart', trafficEligible: true, enterable: true, handling: { accel: 1.18, steer: 1.2 }, scaleTarget: 3.2 },
  { id: 'vehicle-kart-ooli', className: 'kart', trafficEligible: true, enterable: true, handling: { accel: 1.18, steer: 1.2 }, scaleTarget: 3.2 },
  { id: 'vehicle-kart-oopi', className: 'kart', trafficEligible: true, enterable: true, handling: { accel: 1.18, steer: 1.2 }, scaleTarget: 3.2 },
  { id: 'vehicle-kart-oozi', className: 'kart', trafficEligible: true, enterable: true, handling: { accel: 1.2, steer: 1.22 }, scaleTarget: 3.2 },
  { id: 'vehicle-tractor', className: 'utility', trafficEligible: true, enterable: true, handling: { accel: 0.72, steer: 0.66 }, scaleTarget: 4.8 },
  { id: 'vehicle-tractor-police', className: 'utility', trafficEligible: true, enterable: true, handling: { accel: 0.74, steer: 0.68 }, scaleTarget: 4.9 },
  { id: 'vehicle-tractor-shovel', className: 'utility', trafficEligible: true, enterable: true, handling: { accel: 0.68, steer: 0.62 }, scaleTarget: 5.0 },
  { id: 'vehicle-box', className: 'utility', trafficEligible: false, enterable: true, handling: { accel: 0.7, steer: 0.62 }, scaleTarget: 3.9 }
].map((spec) => Object.freeze({
  ...spec,
  modelYawOffset: MODEL_YAW_OFFSET,
  steeringPolarity: -1,
  ...CLASS_DYNAMICS[spec.className]
})));

export const TRAFFIC_VEHICLE_SPECS = Object.freeze(
  VEHICLE_SPECS.filter((spec) => spec.trafficEligible)
);

export function getVehicleSpec(id) {
  return VEHICLE_SPECS.find((spec) => spec.id === id) ?? null;
}
