export class AudioSystem {
  constructor() {
    this.context = null;
  }

  ensureStarted() {
    if (!this.context) {
      const AudioContextClass = window.AudioContext || window.webkitAudioContext;
      if (!AudioContextClass) return;
      this.context = new AudioContextClass();
    }
    if (this.context.state === 'suspended') {
      this.context.resume();
    }
  }

  playUiBlip() {
    if (!this.context) return;
    const oscillator = this.context.createOscillator();
    const gain = this.context.createGain();
    oscillator.type = 'triangle';
    oscillator.frequency.setValueAtTime(520, this.context.currentTime);
    oscillator.frequency.exponentialRampToValueAtTime(720, this.context.currentTime + 0.08);
    gain.gain.setValueAtTime(0.0001, this.context.currentTime);
    gain.gain.exponentialRampToValueAtTime(0.05, this.context.currentTime + 0.01);
    gain.gain.exponentialRampToValueAtTime(0.0001, this.context.currentTime + 0.11);
    oscillator.connect(gain).connect(this.context.destination);
    oscillator.start();
    oscillator.stop(this.context.currentTime + 0.12);
  }

  playMissionStinger() {
    if (!this.context) return;
    [0, 0.09, 0.18].forEach((offset, index) => {
      const oscillator = this.context.createOscillator();
      const gain = this.context.createGain();
      oscillator.type = 'sine';
      oscillator.frequency.value = 440 * (1 + index * 0.25);
      gain.gain.setValueAtTime(0.0001, this.context.currentTime + offset);
      gain.gain.exponentialRampToValueAtTime(0.07, this.context.currentTime + offset + 0.01);
      gain.gain.exponentialRampToValueAtTime(0.0001, this.context.currentTime + offset + 0.16);
      oscillator.connect(gain).connect(this.context.destination);
      oscillator.start(this.context.currentTime + offset);
      oscillator.stop(this.context.currentTime + offset + 0.18);
    });
  }

  updateEngine(speed, active) {
    // Vehicles intentionally remain silent until sampled engine loops are available.
    void speed;
    void active;
  }
}
