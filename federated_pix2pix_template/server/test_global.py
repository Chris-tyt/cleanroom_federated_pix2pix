import os
import torch
from options.test_options import TestOptions
from data import create_dataset
from models import create_model
from util.visualizer import save_images
from util import html

# ========================================
# Parse options
# ========================================
opt = TestOptions().parse()
opt.epoch = 'none'
opt.load_iter = 0
opt.serial_batches = True  # No shuffling
opt.no_flip = True         # No flip for testing
opt.display_id = -1        # No display

# ========================================
# Create dataset and model
# ========================================
dataset = create_dataset(opt)
model = create_model(opt)

# Disable automatic checkpoint loading
def skip_load_networks(self, load_suffix):
    pass
model.load_networks = skip_load_networks.__get__(model)
model.setup(opt)

# ========================================
# Load trained generator weights
# ========================================
load_dir = os.path.join("checkpoints", opt.name)
generator_path = os.path.join(load_dir, "latest_net_G.pth")

print(f"\nLoading weights from: {generator_path}")

if os.path.exists(generator_path):
    # Determine device
    device = f'cuda:{opt.gpu_ids[0]}' if len(opt.gpu_ids) > 0 and opt.gpu_ids[0] >= 0 else 'cpu'
    
    # Load weights
    state_dict = torch.load(generator_path, map_location=device)
    
    # Get actual model (unwrap DataParallel if needed)
    actual_model = model.netG.module if isinstance(model.netG, torch.nn.DataParallel) else model.netG
    
    # Remove 'module.' prefix if exists
    if state_dict and "module." in list(state_dict.keys())[0]:
        state_dict = {k.replace("module.", ""): v for k, v in state_dict.items()}
    
    # Load state dict
    actual_model.load_state_dict(state_dict, strict=False)
    actual_model.eval()
    
    print(f"✓ Weights loaded successfully on {device}")
else:
    print(f"ERROR: Model file not found at {generator_path}")
    exit(1)

# ========================================
# Run testing
# ========================================
test_dir = os.path.join(opt.results_dir, opt.name, "test")
os.makedirs(test_dir, exist_ok=True)

webpage = html.HTML(test_dir, f"Experiment = {opt.name}, Phase = test")

print(f"\nTesting on {len(dataset)} images, saving first {opt.num_test}...\n")

processed_count = 0
for i, data in enumerate(dataset):
    if processed_count >= opt.num_test:
        break
    
    # Run inference
    model.set_input(data)
    model.test()
    
    # Get results
    visuals = model.get_current_visuals()
    img_paths = model.get_image_paths()
    
    # Calculate how many to save from this batch
    current_batch_size = len(img_paths)
    images_to_save = min(current_batch_size, opt.num_test - processed_count)
    
    # Save each image in the batch
    for j in range(images_to_save):
        # Extract single image from batch
        visuals_single = {key: value[j:j+1] for key, value in visuals.items()}
        img_path_single = [img_paths[j]]
        
        # Save
        save_images(webpage, visuals_single, img_path_single, 
                   aspect_ratio=opt.aspect_ratio, width=opt.display_winsize, 
                   use_wandb=opt.use_wandb)
        
        processed_count += 1
        if processed_count % 10 == 0 or processed_count == images_to_save:
            print(f"  Processed {processed_count}/{opt.num_test}")

webpage.save()
print(f"\n✓ Test completed! Results saved in: {test_dir}")
