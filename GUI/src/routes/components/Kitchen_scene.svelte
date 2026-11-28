<script lang="ts">
	import { onMount } from "svelte";
	import * as THREE from "three";
	import { GLTFLoader } from "three/examples/jsm/loaders/GLTFLoader.js";
	import type { ParallaxSettings } from "../overlay/overlay.svelte";
	import { get } from "svelte/store";
	import { head as headStore } from "../head";
	import {
		NEAR,
		FAR,
		eyeTarget,
		frustumEdges,
		headFromMouse,
		lerpEye,
		zoomStep
	} from "../projection";

	//Settings come from the overlay sliders (passed in by +page.svelte).
	let { settings = { intensity: 0.5, depth: 60, smoothing: 0.5 } }: { settings?: ParallaxSettings } = $props();

	const MODEL_PATH = "/models/CS2.1_KitchenScene.glb"; //must match the file name in static/models exactly
	const TARGET_NAME = "RAT"; //in order for that game to work, the playe rhas to look at the Rat, hence the name of the model
	const DWELL_TIME = 2000; //We check if the user found the rat by looking at it for 2000ms

	// Units are metres. The forest is ~9.5 model units across with ~2 unit trees,
	// so x6 gives a ~57 m forest with ~12 m trees.
	const MODEL_SCALE = 6;
	// Where the viewer stands, in model units (before scaling): ground there is
	// y = 0.15, so 0.42 puts the eye 1.6 m up, looking towards the rat at the origin.
	// A Blender empty named "Spawn" overrides this.
	const SPAWN = new THREE.Vector3(0, 0.42, 4);
	const SPAWN_YAW = 0; //radians, turns the view around the spawn point

	let container: HTMLDivElement;

	onMount(() => {
		// Renderer
		const renderer = new THREE.WebGLRenderer({ antialias: true });
		renderer.setPixelRatio(window.devicePixelRatio);
		renderer.outputColorSpace = THREE.SRGBColorSpace;
		container.appendChild(renderer.domElement);

		// Scene
		const scene = new THREE.Scene();
		scene.add(new THREE.AmbientLight(0xffffff, 0.6));
		const sun = new THREE.DirectionalLight(0xffffff, 1.5);
		sun.position.set(2, 4, 3);
		scene.add(sun);

		const camera = new THREE.PerspectiveCamera();

		let zoom = 1;
		let aspect = 1;

		//  Load the Blender model and move it so the spawn point sits at the window
		new GLTFLoader().load(
			MODEL_PATH,
			(gltf) => {
				const model = gltf.scene;
				model.scale.setScalar(MODEL_SCALE);

				const world = new THREE.Group(); // shifted so the spawn point is at the origin
				const pivot = new THREE.Group(); // turns the world around the viewer
				world.add(model);
				pivot.add(world);
				scene.add(pivot);

				world.updateMatrixWorld(true);
				const marker = model.getObjectByName("Spawn");
				const spawn = marker
					? marker.getWorldPosition(new THREE.Vector3())
					: model.localToWorld(SPAWN.clone());
				world.position.copy(spawn).negate();
				pivot.rotation.y = SPAWN_YAW;
			},
			undefined,
			(err) => console.error(`Could not load ${MODEL_PATH}`, err)
		);

		//Eye position
		//TEMPORARY: the mouse stands in for the viewer's head.
		//When eye tracking is ready, set head.x / head.y (-1..1) from it instead.
		// const head = { x: 0, y: 0 };
		const eye = new THREE.Vector3(0, 0, settings.depth / 100);

		/* function onMouseMove(e: MouseEvent) {
			const p = headFromMouse(e.clientX, e.clientY, window.innerWidth, window.innerHeight);
			head.x = p.x;
			head.y = p.y;
		}
		window.addEventListener("mousemove", onMouseMove);
		*/ 
		//Scroll scales the virtual window: smaller window = narrower view = zoom in
		function onWheel(e: WheelEvent) {
			zoom = zoomStep(zoom, e.deltaY);
		}
		container.addEventListener("wheel", onWheel, { passive: true });

		// Keep the canvas the size of its container
		function resize() {
			const w = container.clientWidth;
			const h = container.clientHeight;
			renderer.setSize(w, h);
			aspect = w / h;
		}
		const observer = new ResizeObserver(resize);
		observer.observe(container);
		resize();

		//Off-axis projection
		let frame = 0;

		//logic for checking if the user is looking at the Rat
		const raycaster = new THREE.Raycaster();
		let start_time = 0;
		let found = false;
		let looking = false;

		function isTarget(obj: THREE.Object3D | null): boolean | undefined {
			//Checks the scene files for the rat
			while (obj) {
				if (obj.name === TARGET_NAME) return true;
					obj = obj.parent;
			}
		} 
		function checkView() {
			if (found) return;
			camera.updateMatrixWorld();
			raycaster.setFromCamera(new THREE.Vector2(0, 0), camera);
			const hit = raycaster.intersectObjects(scene.children, true)[0];
			console.log(hit?.object.name);
			const onRat = !!hit && isTarget(hit.object);

			const now = performance.now();
			if (!onRat) { looking = false; return;}
			if (!looking) {looking = true; start_time = now; return;}
			if (now - start_time >= DWELL_TIME) {
				found = true;
				console.log("Rat found");
			}
		}


		function render() {
			const target = eyeTarget(get(headStore), settings);
			const next = lerpEye({ x: eye.x, y: eye.y, z: eye.z }, target, settings.smoothing);
			eye.set(next.x, next.y, next.z);

			//Similar triangles: project the screen's edges onto the near plane, as seen from the eye
			const { left, right, top, bottom } = frustumEdges(eye, zoom, aspect);

			camera.position.copy(eye);
			camera.rotation.set(0, 0, 0); //always face straight into the screen, never at the eye
			camera.projectionMatrix.makePerspective(left, right, top, bottom, NEAR, FAR);
			camera.projectionMatrixInverse.copy(camera.projectionMatrix).invert();

			checkView();
			renderer.render(scene, camera);
			frame = requestAnimationFrame(render);
		}
		render();

		//  Clean up when the component is removed
		return () => {
			cancelAnimationFrame(frame);
			observer.disconnect();
			// window.removeEventListener("mousemove", onMouseMove);
			container.removeEventListener("wheel", onWheel);
			renderer.dispose();
			renderer.domElement.remove();
		};
	});
</script>

<div class="scene" bind:this={container}></div>

<style>
	.scene {
		width: 100vw;
		height: 100vh;
		overflow: hidden;
	}
</style>
