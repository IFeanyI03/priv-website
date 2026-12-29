// Material 3 shapes. Every outline has the same number of points, so CSS can
// morph any shape into any other. This is a plain script, because web pages load
// it beside contentScript.js. Everything else imports it through shapes.js.
globalThis.priveShapes = (() => {
    const POINTS = 180;
    const TURN = 2 * Math.PI;

    const outline = radius => "polygon(" + Array.from({ length: POINTS }, (_, i) => {
        const angle = i / POINTS * TURN;
        const r = 50 * radius(angle);
        return (50 + r * Math.sin(angle)).toFixed(1) + "% " + (50 - r * Math.cos(angle)).toFixed(1) + "%";
    }).join() + ")";

    // A polygon with rounded corners. Each corner is [x, y, rounding].
    function soft(corners) {
        const path = [];
        corners.forEach(([x, y, cut], i) => {
            const toward = ([px, py]) => {
                const length = Math.hypot(px - x, py - y);
                return [x + (px - x) * cut / length, y + (py - y) * cut / length];
            };
            const start = toward(corners.at(i - 1));
            const end = toward(corners[(i + 1) % corners.length]);
            for (let step = 0; step <= 14; step++) {
                const u = step / 14, v = 1 - u;
                path.push([v * v * start[0] + 2 * u * v * x + u * u * end[0],
                    v * v * start[1] + 2 * u * v * y + u * u * end[1]]);
            }
        });
        return angle => {
            const dx = Math.sin(angle), dy = -Math.cos(angle);
            let radius = 0;
            path.forEach((p, i) => {
                const q = path[(i + 1) % path.length];
                const ex = q[0] - p[0], ey = q[1] - p[1], cross = dx * ey - dy * ex;
                if (Math.abs(cross) < 1e-9) return;
                const r = (p[0] * ey - p[1] * ex) / cross, along = (p[0] * dy - p[1] * dx) / cross;
                if (r > 0 && along >= -1e-6 && along <= 1 + 1e-6) radius = Math.max(radius, r);
            });
            return radius;
        };
    }
    const star = (points, inner, cut) => soft(Array.from({ length: 2 * points }, (_, i) => {
        const r = i % 2 ? inner : 1, angle = i * Math.PI / points;
        return [r * Math.sin(angle), -r * Math.cos(angle), cut];
    }));
    const regular = (sides, cut) => soft(Array.from({ length: sides }, (_, i) =>
        [Math.sin(i * TURN / sides), -Math.cos(i * TURN / sides), cut]));
    const cookie = (sides, depth, tilt = 0) => angle => 1 - depth + depth * Math.cos(sides * (angle - tilt));
    const clover = (leaves, offset, tilt = 0) => angle => {
        const size = 1 - offset;
        let radius = 0;
        for (let i = 0; i < leaves; i++) {
            const a = angle - tilt - i * TURN / leaves;
            const inside = size * size - (offset * Math.sin(a)) ** 2;
            if (inside >= 0) radius = Math.max(radius, offset * Math.cos(a) + Math.sqrt(inside));
        }
        return radius;
    };
    function pill(angle) {
        const a = angle - Math.PI / 4, along = Math.abs(Math.cos(a)), across = Math.abs(Math.sin(a));
        const size = .72, half = .28;
        return size / across * along <= half ? size / across
            : half * along + Math.sqrt(size * size - half * half * across * across);
    }

    const shape = {
        square: soft([[-.95, -.95, .6], [.95, -.95, .6], [.95, .95, .6], [-.95, .95, .6]]),
        slanted: soft([[-.82, -.92, .35], [.98, -.92, .35], [.82, .92, .35], [-.98, .92, .35]]),
        arch: soft([[-.92, -.98, .92], [.92, -.98, .92], [.92, .92, .25], [-.92, .92, .25]]),
        fan: soft([[-.88, -.88, .25], [.92, -.88, 1.35], [.92, .92, .25], [-.88, .92, .25]]),
        triangle: soft([[0, -1, .35], [1, .82, .35], [-1, .82, .35]]),
        arrow: soft([[0, -1.05, .5], [1.05, .95, .5], [0, .7, .4], [-1.05, .95, .5]]),
        diamond: soft([[0, -1.05, .32], [.86, 0, .32], [0, 1.05, .32], [-.86, 0, .32]]),
        pentagon: regular(5, .3),
        gem: regular(6, .28),
        oval: angle => 1 / Math.hypot(Math.cos(angle - .8), Math.sin(angle - .8) / .64),
        pill,
        sunny: star(8, .8, .16),
        verySunny: star(8, .68, .16),
        softBurst: star(10, .72, .12),
        burst: star(12, .7, .02),
        cookie4: cookie(4, .12, Math.PI / 4),
        cookie6: cookie(6, .06),
        cookie7: cookie(7, .06),
        cookie9: cookie(9, .045),
        cookie12: cookie(12, .035),
        clover4: clover(4, .5, Math.PI / 4),
        clover8: clover(8, .66),
        flower: clover(10, .72),
    };
    const circleRadius = () => 1;
    // The right half of a split button: round outside, nearly square inside.
    const block = soft([[-1, -1, .32], [1, -1, .32], [1, 1, .32], [-1, 1, .32]]);
    const splitEnd = angle => angle > 0 && angle < Math.PI ? 1 : block(angle);

    // Drawn on first use, so pages that never show a shape do no work.
    const shapes = {};
    for (const name in shape) {
        let drawn;
        Object.defineProperty(shapes, name, { enumerable: true, get: () => drawn ??= outline(shape[name]) });
    }
    Object.freeze(shapes);

    function randomShape(used = [], skip = []) {
        const names = Object.keys(shape).filter(name => !skip.includes(name));
        while (true) {
            const pick = shapes[names.splice(Math.floor(Math.random() * names.length), 1)[0]];
            if (!used.includes(pick) || !names.length) return pick;
        }
    }
    // For shapes that hold an icon or a logo. The skipped ones would cut it off.
    let last;
    const iconShape = () => last = randomShape([last], ["triangle", "arrow", "diamond"]);

    return { circle: outline(circleRadius), splitEnd: outline(splitEnd), shapes, randomShape, iconShape };
})();
