# usage: hy.py image out.glb seed
import sys, time, json, requests
from gradio_client import Client, handle_file
space, host = "tencent/Hunyuan3D-2.1", "tencent-hunyuan3d-2-1.hf.space"
j = requests.get(f"https://huggingface.co/api/spaces/{space}/jwt", headers={"Authorization":"Bearer hf_dummy"}).json()
h = {"Authorization": "Bearer "+j["accessToken"]}
c = Client(f"https://{host}", headers=h, verbose=False)
t=time.time()
res = c.predict(image=handle_file(sys.argv[1]), steps=30, guidance_scale=5.0, seed=int(sys.argv[3]),
        octree_resolution=256, check_box_rembg=True, num_chunks=8000, randomize_seed=False, api_name="/shape_generation")
print("OK sec", round(time.time()-t,1), "faces", res[2].get("number_of_faces"))
r = requests.get(f"https://{host}/file="+res[0]["value"], headers=h); r.raise_for_status()
open(sys.argv[2],"wb").write(r.content)
