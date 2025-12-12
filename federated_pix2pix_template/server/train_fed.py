import torch
from data import create_dataset
from models import create_model
from collections import OrderedDict

def train(model, train_data, opt):
    """Federated training: trains the Pix2Pix model locally and returns updated parameters."""
    model.setup(opt)  # Setup model for training
    model.netG.train()  #Set Generator to training mode
    model.netD.train()  #Set Discriminator to training mode

    local_epochs = opt.n_epochs + opt.n_epochs_decay #if hasattr(opt, "epochs") else 2  # Set number of local epochs
    total_iters = 0

    for epoch in range(local_epochs):
        epoch_loss = 0.0  # Track loss per epoch
        for i, data in enumerate(train_data):
            total_iters += opt.batch_size
            model.set_input(data)  # Load data into the model
            model.optimize_parameters()  # Perform a training step

            #Extract L1 loss for logging
            loss = model.criterionL1(model.fake_B, model.real_B).item()
            epoch_loss += loss  # Accumulate loss

            #Print loss every 10 iterations
            if i % 50 == 0:
                print(f"Epoch [{epoch+1}/{local_epochs}] - Iter [{i}] - Loss: {loss:.6f}")

        #Print average loss at the end of each epoch
        avg_epoch_loss = epoch_loss / len(train_data)
        print(f"Epoch {epoch+1} Completed - Avg Loss: {avg_epoch_loss:.6f}")

    # Extract and return model parameters correctly
    generator = model.netG.state_dict()
    discriminator = model.netD.state_dict()

    g_params = [val.cpu().numpy() for _, val in generator.items()]
    d_params = [val.cpu().numpy() for _, val in discriminator.items()]
    
    # Return both model parameters and dataset size
    return g_params + d_params, len(train_data)  # Return model parameters + dataset size





