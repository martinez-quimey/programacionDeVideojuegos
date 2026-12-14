
extends Node
class_name CriaturasDB

const CRIATURAS := {
	"animales": [
		{
			"id": 0,
			"nombre_es": "Jabalí salvaje",
			"nombre_en": "Wild Boar",
			"descripcion_es": "Un jabalí normal sin nada de especial, pero bastante agresivo. Ataca con sus cuernos con bastante fuerza.",
			"descripcion_en": "An ordinary boar with nothing particularly special about it, but quite aggressive. It attacks with its tusks, striking with considerable force.",
			"sprite": "res://sprites/npc/Jabali/Boar_Attack.png",
			"divisiones": Vector2i(5, 4),
			"fila": 3,
			"columna": 0,
			"derrotas_necesarias": 4
		}
	],

	"yokai_animales": [
		{
			"id": 0,
			"nombre_es": "Eva Two Tails Kitsune",
			"nombre_en": "Eva Two Tails Kitsune",
			"descripcion_es": "Nuestra querida protagonista. Entrenada por un bondadoso lobo Yokai, aprendió a usar sus poderes de fuego con maestría.\n\nEs una poderosa kitsune de 2 colas con habilidades de fuego y extremadamente energética.",
			"descripcion_en": "Our beloved protagonist. Trained by a kind-hearted wolf Yokai, she learned to master her fire powers.\n\nShe is a powerful two-tailed kitsune with fire abilities and an extremely energetic personality.",
			"sprite": "res://sprites/eva/correr/correrSprites.png",
			"divisiones": Vector2i(7, 1),
			"fila": 0,
			"columna": 3,
			"derrotas_necesarias": 0
		},
		{
			"id": 1,
			"nombre_es": "Tsuchigumo",
			"nombre_en": "Tsuchigumo",
			"descripcion_es": "Una araña de las cuevas muy agresiva. Suelta un chillido justo antes de atacar. Es un Yokai extremadamente brutal y peligroso.",
			"descripcion_en": "A very aggressive cave spider. It lets out a shriek just before attacking. It is an extremely brutal and dangerous Yokai.",
			"sprite": "res://sprites/enemigos/araña.png",
			"divisiones": Vector2i(9, 1),
			"fila": 0,
			"columna": 0,
			"derrotas_necesarias": 5
		}
	],

	"tsukumogami": [
		{
			"id": 0,
			"nombre_es": "Kasa-Obake",
			"nombre_en": "Kasa-Obake",
			"descripcion_es": "Un paraguas que, tras ser abandonado durante 100 años, adquirió alma y se convirtió en un Yokai.",
			"descripcion_en": "An umbrella that, after being abandoned for 100 years, gained a soul and became a Yokai.",
			"sprite": "res://sprites/enemigos/paraguas.png",
			"divisiones": Vector2i(2, 1),
			"fila": 0,
			"columna": 0,
			"derrotas_necesarias": 1
		}
	],

	"deidades": [],

	"otros": []
}
