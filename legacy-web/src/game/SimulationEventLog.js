export class SimulationEventLog {
  constructor(limit = 120) {
    this.limit = limit;
    this.events = [];
  }

  record(type, payload) {
    this.events.push({
      type,
      payload,
      timestamp: performance.now()
    });
    if (this.events.length > this.limit) {
      this.events.splice(0, this.events.length - this.limit);
    }
  }

  getSerializableSnapshot() {
    return this.events.map((event) => ({
      type: event.type,
      payload: event.payload,
      timestamp: Math.round(event.timestamp)
    }));
  }

  clear() {
    this.events.length = 0;
  }
}
