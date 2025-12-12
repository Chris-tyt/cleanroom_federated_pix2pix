import flwr as fl
import torch
import os
import numpy as np
from collections import OrderedDict
from typing import List, Tuple, Dict, Optional, Union
from models import create_model
from options.train_options import TrainOptions

# Load model for global aggregation
opt_train = TrainOptions().parse()
net = create_model(opt_train)
net.setup(opt_train)

model_name = opt_train.name  
save_dir = os.path.join("checkpoints", model_name)  
os.makedirs(save_dir, exist_ok=True)

# Save Initial Global Model
torch.save(net.netG.state_dict(), os.path.join(save_dir, "global_netG.pth"))
torch.save(net.netD.state_dict(), os.path.join(save_dir, "global_netD.pth"))
print(f"Initial global model saved: {save_dir}/global_netG.pth, {save_dir}/global_netD.pth")


class SaveModelStrategy(fl.server.strategy.FedAvg):
    """Custom Flower Strategy to Save Model After Each Round"""

    def aggregate_fit(
        self,
        server_round: int,
        results: List[Tuple[fl.server.client_proxy.ClientProxy, fl.common.FitRes]],
        failures: List[Union[Tuple[fl.server.client_proxy.ClientProxy, fl.common.FitRes], BaseException]],
    ) -> Tuple[Optional[fl.common.Parameters], Dict[str, fl.common.Scalar]]:
        
        
        aggregated_parameters, aggregated_metrics = super().aggregate_fit(server_round, results, failures)

        if aggregated_parameters is not None:
            print(f"Saving round {server_round} aggregated model...")

            # Convert `Parameters` to `list[np.ndarray]`
            aggregated_ndarrays = fl.common.parameters_to_ndarrays(aggregated_parameters)

            # Convert `list[np.ndarray]` to PyTorch `state_dict` for Generator
            params_dict = zip(net.netG.state_dict().keys(), aggregated_ndarrays[:len(net.netG.state_dict())])
            gstate_dict = OrderedDict({k: torch.tensor(v) for k, v in params_dict})

            # Convert `list[np.ndarray]` to PyTorch `state_dict` for Discriminator
            params_dict = zip(net.netD.state_dict().keys(), aggregated_ndarrays[len(net.netG.state_dict()):])
            dstate_dict = OrderedDict({k: torch.tensor(v) for k, v in params_dict})

            
            net.netG.load_state_dict(gstate_dict, strict=True)
            net.netD.load_state_dict(dstate_dict, strict=True)

            
            torch.save(net.netG.state_dict(), os.path.join(save_dir, f"model_round_{server_round}_netG.pth"))
            torch.save(net.netD.state_dict(), os.path.join(save_dir, f"model_round_{server_round}_netD.pth"))

            print(f"Global model saved at round {server_round}")

        return aggregated_parameters, aggregated_metrics


# Initialize Custom SaveModelStrategy
strategy = SaveModelStrategy()

# Start Flower server
fl.server.start_server(
    server_address="10.99.101.129:5090",
    config=fl.server.ServerConfig(num_rounds=5),
    strategy=strategy,
)

# Save Final Model (Extract Latest Round)
list_of_files = [fname for fname in os.listdir(save_dir) if fname.startswith("model_round_")]
if list_of_files:
    latest_round_file_G = max([f for f in list_of_files if "netG" in f], key=lambda x: os.path.getctime(os.path.join(save_dir, x)))
    latest_round_file_D = max([f for f in list_of_files if "netD" in f], key=lambda x: os.path.getctime(os.path.join(save_dir, x)))

    print(f"Loading latest trained model: {latest_round_file_G}, {latest_round_file_D}")

    netG_state = torch.load(os.path.join(save_dir, latest_round_file_G))
    netD_state = torch.load(os.path.join(save_dir, latest_round_file_D))

    net.netG.load_state_dict(netG_state)
    net.netD.load_state_dict(netD_state)

    torch.save(netG_state, os.path.join(save_dir, "latest_net_G.pth"))
    torch.save(netD_state, os.path.join(save_dir, "latest_net_D.pth"))

    print(f"Final trained model saved as latest_net_G.pth, latest_net_D.pth")
else:
    print("ERROR: No trained model found after FL rounds!")












