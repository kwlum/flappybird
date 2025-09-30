const std = @import("std");
const rl = @import("raylib");
const Color = rl.Color;

const screen_width = 280;
const screen_height = 512;
const x_velocity: f32 = -100.0;
const gravity_y: f32 = 100.0;
const pipe_gaps = [_]f32{ 90.0, 105.0, 120.0 };
const pipe_heights = [_]f32{ 60.0, 120.0, 180.0, 240.0 };

const atlas = struct {
    const background = rl.Rectangle.init(2, 467, 288, 512);
    const floor = rl.Rectangle.init(2, 84, 336, 112);
    const gameover = rl.Rectangle.init(2, 40, 192, 42);
    const message = rl.Rectangle.init(2, 198, 184, 267);
    const pipe = rl.Rectangle.init(292, 659, 52, 320);
    const bird_up = rl.Rectangle.init(100, 14, 34, 24);
    const bird_mid = rl.Rectangle.init(318, 633, 34, 24);
    const bird_down = rl.Rectangle.init(258, 58, 34, 24);
    const nums = [_]rl.Rectangle{
        rl.Rectangle.init(188, 429, 24, 36),
        rl.Rectangle.init(292, 583, 16, 36),
        rl.Rectangle.init(2, 2, 24, 36),
        rl.Rectangle.init(214, 429, 24, 36),
        rl.Rectangle.init(400, 905, 24, 36),
        rl.Rectangle.init(292, 621, 24, 36),
        rl.Rectangle.init(188, 391, 24, 36),
        rl.Rectangle.init(196, 46, 24, 36),
        rl.Rectangle.init(400, 943, 24, 36),
        rl.Rectangle.init(426, 943, 24, 36),
    };
};

const StaticSprite = struct {
    texture: rl.Texture,
    region: rl.Rectangle,
    pos: rl.Vector2 = rl.Vector2.init(0.0, 0.0),

    fn render(self: *const StaticSprite) void {
        rl.drawTextureRec(self.texture, self.region, self.pos, Color.white);
    }
};

const Floor = struct {
    texture: rl.Texture,
    region: rl.Rectangle,
    pos: [2]rl.Vector2 = .{ rl.Vector2.init(0.0, floor_y), rl.Vector2.init(336.0, floor_y) },
    velocity: rl.Vector2 = rl.Vector2.init(0.0, 0.0),

    const floor_y = screen_height - 80.0;

    fn reset(self: *Floor) void {
        self.velocity = rl.Vector2.init(0.0, 0.0);
        self.pos[0].x = 0.0;
        self.pos[1].x = 336.0;
    }

    fn update(self: *Floor, frame_time: f32) void {
        self.pos[0].x += self.velocity.x * frame_time;
        self.pos[1].x += self.velocity.x * frame_time;

        if (self.pos[0].x < -336.0) self.pos[0].x = 336;
        if (self.pos[1].x < -336.0) self.pos[1].x = 336;
    }

    fn render(self: *const Floor) void {
        rl.drawTextureRec(self.texture, self.region, self.pos[0], Color.white);
        rl.drawTextureRec(self.texture, self.region, self.pos[1], Color.white);
    }
};

const Pipe = struct {
    texture: rl.Texture,
    region: rl.Rectangle,
    pos: rl.Vector2 = rl.Vector2.init(100.0, 100.0),
    gaps: f32 = pipe_gaps[0],
    origin: rl.Vector2 = rl.Vector2.init(26.0, 0.0),
    velocity: rl.Vector2 = rl.Vector2.init(0.0, 0.0),
    scored: bool = false,

    fn reset(self: *Pipe) void {
        self.velocity = rl.Vector2.init(0.0, 0.0);
        self.gaps = pipe_gaps[0];
        self.pos.x = 420;
        self.scored = false;
    }

    fn randomize(self: *Pipe, rand: std.Random) void {
        const gap_index = rand.intRangeLessThan(usize, 0, pipe_gaps.len);
        const pipe_height_index = rand.intRangeLessThan(usize, 0, pipe_heights.len);
        self.pos.y = pipe_heights[pipe_height_index];
        self.gaps = pipe_gaps[gap_index];
        self.scored = false;
    }

    fn bounds(self: *const Pipe) [2]rl.Rectangle {
        return .{
            .{
                .x = self.pos.x - self.origin.x + 1,
                .y = self.pos.y - self.origin.y - self.region.height - 2,
                .width = self.region.width - 2,
                .height = self.region.height,
            },
            .{
                .x = self.pos.x - self.origin.x + 1,
                .y = self.pos.y - self.origin.y + self.gaps + 2,
                .width = self.region.width - 2,
                .height = self.region.height,
            },
        };
    }

    fn update(self: *Pipe, rand: std.Random, frame_time: f32) void {
        self.pos.x += self.velocity.x * frame_time;

        if (self.pos.x < -60.0) {
            self.randomize(rand);
            self.pos.x = 420;
        }
    }

    fn render(self: *const Pipe) void {
        rl.drawTexturePro(
            self.texture,
            self.region,
            .{
                .x = self.pos.x,
                .y = self.pos.y,
                .width = self.region.width,
                .height = self.region.height,
            },
            self.origin,
            180.0,
            Color.white,
        );
        rl.drawTexturePro(
            self.texture,
            self.region,
            .{
                .x = self.pos.x,
                .y = self.pos.y + self.gaps,
                .width = self.region.width,
                .height = self.region.height,
            },
            self.origin,
            0.0,
            Color.white,
        );
    }
};

const Bird = struct {
    texture: rl.Texture,
    regions: [3]rl.Rectangle,
    pos: rl.Vector2 = rl.Vector2.init(100.0, 180.0),
    velocity: rl.Vector2 = rl.Vector2.init(0.0, 0.0),
    origin: rl.Vector2 = rl.Vector2.init(17.0, 12.0),
    rotation: f32 = 0.0,
    anim_index: usize = 0,
    anim_time: f32 = 0,

    fn reset(self: *Bird) void {
        self.pos = rl.Vector2.init(100.0, 180.0);
        self.velocity = rl.Vector2.init(0.0, 0.0);
        self.anim_index = 0;
        self.anim_time = 0;
        self.rotation = 0.0;
    }

    fn bounds(self: *const Bird) rl.Rectangle {
        return .{
            .x = self.pos.x - self.origin.x + 4,
            .y = self.pos.y - self.origin.y + 1,
            .width = self.regions[0].width - 8,
            .height = self.regions[0].height - 2,
        };
    }

    fn update(self: *Bird, flap: bool, frame_time: f32) void {
        if (flap) self.velocity.y -= 600.0;
        self.velocity.y += 20;
        self.velocity.y = std.math.clamp(self.velocity.y, -360.0, 400.0);
        self.pos.y += self.velocity.y * frame_time;

        self.anim_time += frame_time;
        if (self.anim_time > 0.1) {
            self.anim_time = 0.0;
            self.anim_index = (self.anim_index + 1) % 2;
        }

        if (self.velocity.y > 0.0) self.anim_index = 2;
        self.rotation = if (self.velocity.y < 0.0) -30.0 else 0.0;
    }

    fn render(self: *const Bird) void {
        rl.drawTexturePro(
            self.texture,
            self.regions[self.anim_index],
            .{
                .x = self.pos.x,
                .y = self.pos.y,
                .width = self.regions[0].width,
                .height = self.regions[0].height,
            },
            self.origin,
            self.rotation,
            Color.white,
        );
        // const box = self.bounds();
        // rl.drawRectangleLinesEx(box, 1.0, Color.red);
    }
};

const Score = struct {
    texture: rl.Texture,
    regions: [10]rl.Rectangle,
    pos: rl.Vector2 = rl.Vector2.init(0.0, 0.0),
    score: u16 = 0,

    fn reset(self: *Score) void {
        self.pos = rl.Vector2.init(0.0, 10.0);
        self.score = 0;
    }

    fn add(self: *Score) void {
        self.score += 1;
    }

    fn render(self: *const Score) void {
        const nums = [_]u16{
            self.score / 100 % 10,
            self.score / 10 % 10,
            self.score % 10,
        };
        var mid_x: f32 = screen_width * 0.5;

        if (nums[0] != 0) {
            rl.drawTextureRec(
                self.texture,
                self.regions[nums[0]],
                .{
                    .x = mid_x - 36.0,
                    .y = self.pos.y,
                },
                Color.white,
            );

            mid_x += 12.0;
        }

        if (nums[1] != 0 or nums[0] != 0) {
            rl.drawTextureRec(
                self.texture,
                self.regions[nums[1]],
                .{
                    .x = mid_x - 24.0,
                    .y = self.pos.y,
                },
                Color.white,
            );

            mid_x += 12.0;
        }

        rl.drawTextureRec(
            self.texture,
            self.regions[nums[2]],
            .{
                .x = mid_x - 12.0,
                .y = self.pos.y,
            },
            Color.white,
        );
    }
};

const Timer = struct {
    elapsed: f32 = 0.0,
    time: f32 = 0.0,
    count: usize = 0,
    tick: bool = false,

    fn reset(self: *Timer) void {
        self.* = .{};
    }

    fn update(self: *Timer, frame_time: f32) void {
        self.tick = false;
        self.time += frame_time;
        self.elapsed += frame_time;

        if (self.time > 1.0) {
            self.time -= 1.0;
            self.tick = true;
            self.count += 1;
        }
    }
};

const App = struct {
    floor: Floor,
    background: StaticSprite,
    message: StaticSprite,
    gameover: StaticSprite,
    pipes: [3]Pipe,
    bird: Bird,
    timer: Timer,
    score: Score,
    hit: rl.Sound,
    wing: rl.Sound,
    point: rl.Sound,
    rand: std.Random,
    state: State = .idle,
    next_state: State = .idle,
    end: bool = false,

    const State = enum {
        menu,
        app,
        end,
        idle,
    };
};

var app: App = undefined;

fn render() void {
    switch (app.next_state) {
        .menu => {
            app.state = .menu;
            app.next_state = .idle;
            app.floor.reset();
            app.timer.reset();
            app.score.reset();
        },
        .app => {
            app.state = .app;
            app.next_state = .idle;

            const pipe_xs = [_]f32{ 420.0, 580.0, 720.0 };
            for (&app.pipes, 0..) |*pipe, i| {
                pipe.reset();
                pipe.randomize(app.rand);
                pipe.pos.x = pipe_xs[i];
                pipe.velocity.x = x_velocity;
            }

            app.floor.reset();
            app.floor.velocity.x = x_velocity;
            app.bird.reset();
            app.score.reset();
            app.timer.reset();
        },
        .end => {
            app.state = .end;
            app.next_state = .idle;
            app.timer.reset();
        },
        .idle => {},
    }

    switch (app.state) {
        .menu => {
            var start = false;

            // input
            if (rl.isKeyPressed(rl.KeyboardKey.space) or rl.isMouseButtonPressed(rl.MouseButton.left)) start = true;

            // update
            if (start) {
                app.next_state = .app;
            }

            // render
            rl.beginDrawing();
            defer rl.endDrawing();

            rl.clearBackground(Color.black);
            app.background.render();
            app.floor.render();
            app.message.render();
        },
        .app => {
            var flap = false;
            var point_scored = false;
            var hit = false;
            const frame_time = rl.getFrameTime();

            // input
            if (rl.isKeyPressed(rl.KeyboardKey.space) or rl.isMouseButtonPressed(rl.MouseButton.left)) flap = true;

            // update
            app.timer.update(frame_time);

            const bird_bounds = app.bird.bounds();
            if (bird_bounds.y < 0.0 or bird_bounds.y + bird_bounds.height > Floor.floor_y) {
                hit = true;
                app.next_state = .end;
            }

            for (&app.pipes) |*pipe| {
                const pipe_bounds = pipe.bounds();
                const collided = rl.checkCollisionRecs(bird_bounds, pipe_bounds[0]) or rl.checkCollisionRecs(bird_bounds, pipe_bounds[1]);
                if (collided) {
                    hit = true;
                    app.next_state = .end;
                }

                if (!pipe.scored and bird_bounds.x > pipe.pos.x + 1.0) {
                    pipe.scored = true;
                    point_scored = true;
                    app.score.add();
                }
            }

            app.floor.update(frame_time);
            app.pipes[0].update(app.rand, frame_time);
            app.pipes[1].update(app.rand, frame_time);
            app.pipes[2].update(app.rand, frame_time);
            app.bird.update(flap, frame_time);

            if (flap) rl.playSound(app.wing);
            if (point_scored) rl.playSound(app.point);
            if (hit) rl.playSound(app.hit);

            rl.beginDrawing();
            defer rl.endDrawing();

            rl.clearBackground(Color.black);
            app.background.render();
            app.pipes[0].render();
            app.pipes[1].render();
            app.pipes[2].render();
            app.floor.render();
            app.bird.render();
            app.score.render();
        },
        .end => {
            var quit = false;
            var restart = false;
            if (rl.windowShouldClose() or rl.isKeyPressed(rl.KeyboardKey.escape)) quit = true;
            if (rl.isKeyPressed(rl.KeyboardKey.space) or rl.isMouseButtonPressed(rl.MouseButton.left)) restart = true;

            app.timer.update(rl.getFrameTime());

            if (restart and app.timer.elapsed > 0.8) app.next_state = .app;
            if (quit) app.next_state = .menu;

            rl.beginDrawing();
            defer rl.endDrawing();

            rl.clearBackground(Color.black);
            app.background.render();
            app.pipes[0].render();
            app.pipes[1].render();
            app.pipes[2].render();
            app.floor.render();
            app.bird.render();
            if (app.timer.elapsed > 0.5) app.gameover.render();
            app.score.render();
        },
        .idle => {},
    }
}

pub fn main() !void {
    var prng = std.Random.DefaultPrng.init(123123);
    app.rand = prng.random();

    rl.initWindow(screen_width, screen_height, "Main App");
    defer rl.closeWindow();

    rl.initAudioDevice();
    defer rl.closeAudioDevice();

    const spritesheet = try rl.loadTexture("resources/spritesheet.png");
    defer rl.unloadTexture(spritesheet);

    app.hit = try rl.loadSound("resources/hit.ogg");
    defer rl.unloadSound(app.hit);

    app.wing = try rl.loadSound("resources/wing.ogg");
    defer rl.unloadSound(app.wing);

    app.point = try rl.loadSound("resources/point.ogg");
    defer rl.unloadSound(app.point);

    app.background = .{
        .texture = spritesheet,
        .region = atlas.background,
        .pos = rl.Vector2.init(-4.0, 0.0),
    };

    app.message = .{
        .texture = spritesheet,
        .region = atlas.message,
        .pos = rl.Vector2.init(
            (screen_width - 184.0) / 2.0,
            (screen_height - 400.0) / 2.0,
        ),
    };

    app.gameover = .{
        .texture = spritesheet,
        .region = atlas.gameover,
        .pos = rl.Vector2.init(
            (screen_width - 192.0) / 2.0,
            180.0,
        ),
    };

    app.floor = .{
        .texture = spritesheet,
        .region = atlas.floor,
    };

    app.pipes = .{
        .{
            .texture = spritesheet,
            .region = atlas.pipe,
            .pos = rl.Vector2.init(420.0, 100.0),
        },
        .{
            .texture = spritesheet,
            .region = atlas.pipe,
            .pos = rl.Vector2.init(580.0, 100.0),
        },
        .{
            .texture = spritesheet,
            .region = atlas.pipe,
            .pos = rl.Vector2.init(740.0, 100.0),
        },
    };

    app.bird = .{
        .texture = spritesheet,
        .regions = [_]rl.Rectangle{
            atlas.bird_mid,
            atlas.bird_down,
            atlas.bird_up,
        },
    };

    app.score = .{
        .texture = spritesheet,
        .regions = atlas.nums,
        .score = 0,
    };

    app.timer = .{};

    rl.setTargetFPS(60);
    std.os.emscripten.emscripten_set_main_loop(@ptrCast(&render), 0, 1);
}
