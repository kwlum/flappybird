const std = @import("std");
const rlz = @import("raylib_zig");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{
        .default_target = .{
            .cpu_arch = .wasm32,
            .os_tag = .emscripten,
        },
    });
    const optimize = b.standardOptimizeOption(.{
        .preferred_optimize_mode = .ReleaseSmall,
    });

    const mod = b.createModule(.{
        .root_source_file = b.path("src/main.zig"),
        .target = target,
        .optimize = optimize,
    });

    const raylib_dep = b.dependency("raylib_zig", .{
        .target = target,
        .optimize = optimize,
    });

    const raylib = raylib_dep.module("raylib");
    const raygui = raylib_dep.module("raygui");
    const raylib_artifact = raylib_dep.artifact("raylib");

    mod.linkLibrary(raylib_artifact);
    mod.addImport("raylib", raylib);
    mod.addImport("raygui", raygui);

    const run_step = b.step("run", "Run the app");
    const emsdk = rlz.emsdk;
    const wasm = b.addLibrary(.{
        .name = "flappybird",
        .root_module = mod,
    });

    const install_dir: std.Build.InstallDir = .{ .custom = "web" };
    const emcc_flags = emsdk.emccDefaultFlags(b.allocator, .{ .optimize = optimize });
    const emcc_settings = emsdk.emccDefaultSettings(b.allocator, .{ .optimize = optimize });

    const emcc_step = emsdk.emccStep(b, raylib_artifact, wasm, .{
        .optimize = optimize,
        .flags = emcc_flags,
        .settings = emcc_settings,
        .shell_file_path = emsdk.shell(raylib_dep.builder),
        .install_dir = install_dir,
        .embed_paths = &.{.{ .src_path = "resources/" }},
    });
    b.getInstallStep().dependOn(emcc_step);

    const emrun_step = emsdk.emrunStep(
        b,
        b.getInstallPath(install_dir, "index.html"),
        &.{},
    );
    emrun_step.dependOn(emcc_step);
    run_step.dependOn(emrun_step);
}
