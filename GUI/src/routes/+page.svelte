<script lang="ts">
    import type { Component } from "svelte";
	import "../styles/landing.css"
	import Overlay, { type ParallaxSettings } from "./overlay/overlay.svelte";
	import { initHead } from "./head";
	import { fade } from "svelte/transition";

	const modules = import.meta.glob<{default: Component}>('./components/*.svelte');
	const loaders = Object.values(modules);
	
	let started = $state(false);
	let index = $state(0);
	let current = $derived(loaders[index]());

	let settings = $state<ParallaxSettings>({ intensity: 0.5, depth: 60, smoothing: 0.5 });

	//start the eye bridge on mount, disconnect when the component is removed
	$effect(() => {
		if (!started) return;
		return initHead();
	});

	function keyboard_swap(event: KeyboardEvent) {
		if (!started) return;
		switch (event.key) {
			case "ArrowRight":
				swap(1);
				break;
			case "ArrowLeft":
				swap(-1);
				break;
			default:
				return;
		}
	}

	function swap(direction: 1 | -1) {
		const len = loaders.length;
		index = (index + direction + len) % len;
	}


	// main menu effects variables
	let mx = $state(0.5);
	let my = $state(0.5);
	let tx = 0.5;
	let ty = 0.5;

	function track(e: MouseEvent) {
		tx = e.clientX / window.innerWidth;
		ty = e.clientY / window.innerHeight;
	}

	const facts = [
		"Astronomers measure distances to nearby stars with parallax it's where the word “parsec” comes from.",
		"In 1838, Friedrich Bessel made the first measurement of a star's parallax.",
		"The Gaia space telescope has measured the parallax of over a billion stars.",
		"Your brain uses motion parallax constantly: nearby things slide past faster than distant ones.",
		"Close one eye, then the other the jump you see is parallax between your two eyes.",
		"Side-scrolling games fake depth by moving background layers slower than the foreground.",
	];

	let factIndex = $state(0);
	
	// facts state
	$effect(() => {
		if (started) return;
		const id = setInterval(() => {
			factIndex = (factIndex + 1) % facts.length;
		}, 6000);
		return () => clearInterval(id);
	});

	$effect(() => {
		if (started) return;
		let frame = 0;
		const tick = () => {
			mx += (tx - mx) * 0.08;
			my += (ty - my) * 0.08;
			frame = requestAnimationFrame(tick);
		};
		tick();
		return () => cancelAnimationFrame(frame);
	});
</script>

{#if !started}
	<div
		class="start"
		style="--mx: {mx}; --my: {my};"
		onmousemove={track}
		role="presentation"
	>
		<div class="layer grid"></div>
		<div class="layer grid lit"></div>

		<div class="menu">
			<h1>Paralax</h1>
			<div class="fact">
				{#key factIndex}
					<p transition:fade={{ duration: 400 }}>{facts[factIndex]}</p>
				{/key}
			</div>
			<button onclick={() => (started = true)}>Start</button>
		</div>
		<footer class="credits">
			Made by [Name] · [Name] · [Name] · [Name] - Project 2-1
		</footer>
	</div>
{:else}
	<main class="container">
		<div class="scene">
			{#await current then mod}
				<mod.default {settings} />
			{:catch err}
				<p class="error">failed to load component {err.message}</p>
			{/await}
		</div>
	</main>

	<Overlay {swap} bind:settings />
{/if}

<svelte:window onkeydown={keyboard_swap} />
