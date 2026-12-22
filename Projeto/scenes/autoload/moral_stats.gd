class_name MoralStats
extends Resource

## The values of the man's hidden moral record (#169).

@export_group("Temptations")
## Points a temptation missing from the offer catalog adds.
@export_range(0.0, 5.0, 0.05) var unknown_temptation_points: float = 1.0

@export_group("Meals")
## Points each demon he eats with the demon's stomach adds, every time: eating for its own sake is a sin.
@export_range(0.0, 2.0, 0.05) var meal_points: float = 0.1

@export_group("Tone")
## Points each arrogant answer adds.
@export_range(0.0, 2.0, 0.05) var arrogant_answer_points: float = 0.5
## Points each humble answer takes off, only from what arrogant answers added (ADR 0081).
@export_range(0.0, 2.0, 0.05) var humble_answer_points: float = 0.5

@export_group("Listening")
## Seconds he can listen to an offer before refusing it with nothing counted.
@export_range(0.0, 30.0, 0.5, "suffix:s") var listening_grace: float = 3.0
## Points for each second he listens past Listening Grace.
@export_range(0.0, 1.0, 0.01, "suffix:/s") var listening_points_per_second: float = 0.1
## The most points one offer can add by listening, however long he stays.
@export_range(0.0, 5.0, 0.05) var most_listening_points: float = 0.5

@export_group("Stages")
## Points from which his speech takes the first worse variant (stage 1).
@export_range(0.0, 20.0, 0.05) var stage_1_points: float = 1.0
## Points from which it takes the worst (stage 2).
@export_range(0.0, 20.0, 0.05) var stage_2_points: float = 3.0
