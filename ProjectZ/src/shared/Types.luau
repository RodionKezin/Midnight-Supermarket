--!strict
export type Controls = { gas: number, steer: number, drift: boolean }
export type Entry = {
	id: number,
	name: string,
	beast: string,
	car: string,
	look: { [string]: string },
	formLimit: number,
	talents: { [string]: number },
	assist: boolean,
	bot: string?,
	team: number?,
}
export type Point = {
	x: number,
	y: number,
	z: number,
	dx: number,
	dz: number,
	slope: number,
	turn: number,
	bank: number,
}
export type Circuit = {
	length: number,
	width: number,
	step: number,
	points: { Point },
	gates: { number },
	config: any,
}
export type Wallet = { coins: number, tokens: number, parts: number, crystals: number, seals: number }
export type Bond = {
	xp: number,
	trust: number,
	form: number,
	mastery: { number },
	skills: { [string]: number },
	trial: boolean,
}
export type Profile = {
	version: number,
	beast: string,
	car: string,
	beasts: { [string]: Bond },
	cars: { [string]: number },
	xp: number,
	wallet: Wallet,
	stats: { [string]: number },
	records: { [string]: number },
	ghosts: { [string]: { version: number, ms: number, blob: string, car: string, beast: string } },
	owned: { [string]: boolean },
	look: { [string]: string },
	achievements: { [string]: boolean },
	story: { step: number, flags: { [string]: boolean }, puzzle: number, progress: number },
	online: { rating: number, season: number, best: number, races: number, wins: number },
	reputation: { [string]: number },
	settings: { [string]: any },
	keys: { [string]: string },
	title: string,
	receipts: { string },
	lastMode: string,
}
return {}
