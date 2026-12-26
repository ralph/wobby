// The landing page's animations. Every element is in its end state in the HTML; this script only moves it there.
// With "reduce motion" on it does nothing, except that Wobby still smiles when tapped.
import { gsap } from 'gsap';
import { ScrollTrigger } from 'gsap/ScrollTrigger';

const wobby = document.querySelector<HTMLButtonElement>('#wobby')!;
const laughing = wobby.querySelector('.laughing')!;
const calm = wobby.querySelector('.calm')!;
const still = document.querySelector<HTMLButtonElement>('#still')!;
const reduce = matchMedia('(prefers-reduced-motion: reduce)');
let moving = !reduce.matches;

const smile = (on: boolean) => {
  gsap.set(laughing, { opacity: on ? 1 : 0 });
  gsap.set(calm, { opacity: on ? 0 : 1 });
};

/** Plays loops only while `trigger` is on screen. */
const whileVisible = (trigger: string, ...loops: gsap.core.Animation[]) =>
  ScrollTrigger.create({
    trigger,
    start: 'top bottom',
    end: 'bottom top',
    onToggle: (self) => loops.forEach((loop) => (self.isActive ? loop.play() : loop.pause())),
  });

/** Up out of the water in an arc and back in, laughing. */
let jump: gsap.core.Timeline | undefined;
function leap() {
  if (jump?.isActive()) return;
  if (!moving) {
    smile(true);
    setTimeout(() => smile(false), 1200);
    return;
  }
  const body = wobby.firstElementChild;
  const height = wobby.offsetWidth * 0.28; // low enough to leave the text above her readable
  jump = gsap
    .timeline({ onStart: () => smile(true), onComplete: () => smile(false) })
    .to(body, { y: height * 0.22, rotation: -8, duration: 0.25, ease: 'power2.out' })
    .to(body, { y: -height, duration: 0.5, ease: 'power2.out' })
    .to(body, { rotation: 24, duration: 0.95, ease: 'sine.inOut' }, '<')
    .to(body, { y: height * 0.3, duration: 0.5, ease: 'power2.in' }, '-=.45')
    .to(body, { y: 0, rotation: 0, duration: 0.9, ease: 'elastic.out(1, .6)' });
}

function start() {
  gsap.registerPlugin(ScrollTrigger);

  const loop = { repeat: -1, yoyo: true, ease: 'sine.inOut', paused: true };
  whileVisible(
    '.hero',
    gsap.to('.waves', { x: -240, duration: 5, repeat: -1, ease: 'none', paused: true }),
    gsap.to('.cloud', { x: 40, duration: 14, stagger: 3, ...loop }),
    gsap.to('.fish', { x: -22, y: 8, duration: 2.6, stagger: 0.5, ...loop }),
    gsap.to(wobby, { y: 14, rotation: 2, duration: 2.2, ...loop }),
    gsap.to('.marieke', { y: -12, rotation: -2, duration: 2.7, ...loop }),
    gsap.timeline({ repeat: -1, repeatDelay: 7, delay: 1.2, paused: true }).call(leap).to({}, { duration: 2.2 }),
  );
  whileVisible('.dive', gsap.to('.air', { y: -90, x: 12, duration: 5, stagger: 0.6, ...loop }));
  whileVisible('.friends', gsap.to('.friend', { y: -10, duration: 1.9, stagger: 0.4, ...loop }));
  whileVisible(
    '.finale',
    gsap.to('.party', { y: 10, rotation: 0.8, duration: 2.8, ...loop }),
    gsap.to('.weed', { rotation: 5, transformOrigin: '50% 100%', duration: 2.4, stagger: 0.6, ...loop }),
  );

  gsap.from('.controls li', {
    y: 50, opacity: 0, duration: 0.6, stagger: 0.12, ease: 'back.out(1.6)',
    scrollTrigger: { trigger: '.controls', start: 'top 85%' },
  });
  gsap.utils.toArray<HTMLElement>('.journey').forEach((journey, index) => {
    const from = index % 2 ? 1 : -1;
    gsap
      .timeline({ scrollTrigger: { trigger: journey, start: 'top 75%' } })
      .from(journey.querySelector('.shot'), { rotation: from * 3, y: 50, opacity: 0, duration: 0.7, ease: 'power3.out' })
      .from(journey.querySelector('.guest'), { x: from * -90, y: 30, opacity: 0, duration: 0.7, ease: 'back.out(1.7)' }, '-=.3');
  });

  still.hidden = false;
  still.addEventListener('click', stop, { once: true });
  reduce.addEventListener('change', (event) => event.matches && stop(), { once: true });
}

/** Stops every animation for good and puts each element back in its end state. */
function stop() {
  moving = false;
  ScrollTrigger.killAll();
  gsap.globalTimeline.clear();
  gsap.set('.waves, .cloud, .fish, .marieke, .air, .friend, .party, .weed, .controls li, .shot, .guest', { clearProps: 'all' });
  gsap.set([wobby, wobby.firstElementChild], { clearProps: 'all' });
  smile(false);
  still.hidden = true;
}

wobby.addEventListener('click', leap);
if (moving) start();
