import torch
from data import create_dataset
from models import create_model
from collections import OrderedDict

def test(model, test_data, opt, round_num=""):
    """Federated evaluation: tests the received global model on local data."""
    model.setup(opt)  
    model.eval()  

    loss_total = 0.0
    num_samples = 0

    for i, data in enumerate(test_data):
        model.set_input(data)  
        model.test()  

        visuals = model.get_current_visuals()  # Get generated images
        img_path = model.get_image_paths()  # Image paths (for debugging)

        if i % 10 == 0:  # Occasionally print progress
            print(f"Evaluating test image: {img_path[0]}")

        loss_total += model.criterionL1(model.fake_B, model.real_B).item()
        num_samples += 1

    avg_loss = loss_total / num_samples if num_samples > 0 else 0.0

    print(f"Round {round_num}: Average Loss = {avg_loss}")

    return avg_loss




