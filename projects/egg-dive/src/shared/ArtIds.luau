-- 로블록스에 올린 그림과 모형의 번호. art/upload.py 가 채웁니다. 0 이면 아직 올리지 않은 상태이며, 게임은 기본 도형으로 보입니다.
return {
	sheets = { 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0 },
	comic = { 0, 0, 0, 0 },
	single = { burst = 0, dots = 0, speed = 0, stripe = 0, stud = 0, vignette = 0 },
	palette = { 0, 0, 0, 0, 0 }, -- 보통, 황금, 유리, 무지개, 그림자 (Config.Variants 순서)
	models = { Pets = 0, Eggs = 0, Props = 0, World = 0 },
}
