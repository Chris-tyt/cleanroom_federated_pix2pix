import flwr as fl
import torch
from collections import OrderedDict
from models import create_model
from train_fed import train
from test_fed import test
from options.train_options import TrainOptions
from data import create_dataset

class FlowerClient(fl.client.NumPyClient):
    def __init__(self, opt_train):
        self.opt_train = opt_train        
        self.opt_train.num_threads = 0  
        self.train_data = create_dataset(opt_train)
        
        self.net = create_model(opt_train)
        self.net.setup(opt_train)

    def get_parameters(self, config):
        """Extract model parameters (Generator & Discriminator)"""
        generator = self.net.netG.state_dict()
        discriminator = self.net.netD.state_dict()
        g = [val.cpu().numpy() for _, val in generator.items()]
        d = [val.cpu().numpy() for _, val in discriminator.items()]
        return g + d

    def set_parameters(self, parameters):
        """Load model parameters from global model"""
        generator = self.net.netG.state_dict()
        discriminator = self.net.netD.state_dict()

        len_gparam = len([val.cpu().numpy() for _, val in generator.items()])
        len_dparam = len([val.cpu().numpy() for _, val in discriminator.items()])

        params_dict = zip(generator.keys(), parameters[:len_gparam])
        gstate_dict = OrderedDict({k: torch.tensor(v) for k, v in params_dict})

        params_dict = zip(discriminator.keys(), parameters[len_gparam:len_dparam+len_gparam])
        dstate_dict = OrderedDict({k: torch.tensor(v) for k, v in params_dict})

        self.net.netG.load_state_dict(gstate_dict)
        self.net.netD.load_state_dict(dstate_dict)

    def fit(self, parameters, config):
        """Perform local training and send updated model parameters to the server"""
        self.net.setup(self.opt_train)
        self.set_parameters(parameters)
        
        
        updated_params, dataset_size = train(self.net, self.train_data, self.opt_train)
        return updated_params, dataset_size, {}

    def evaluate(self, parameters, config):
        """Evaluate the model locally"""
        self.set_parameters(parameters)
        loss = test(self.net, self.train_data, self.opt_train)  # Run evaluation
        return loss, len(self.train_data), {"accuracy": 1.0 - loss}  # Placeholder accuracy


opt_train = TrainOptions().parse()


fl.client.start_numpy_client(server_address="0.0.0.0:5060", client=FlowerClient(opt_train))







