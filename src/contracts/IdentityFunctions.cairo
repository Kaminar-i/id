use core::poseidon::poseidon_hash_span;
use starknet::{ContractAddress, get_block_timestamp, get_caller_address};
use core::num::traits::Zero; 
use starknet::storage::{StoragePointerReadAccess, StoragePointerWriteAccess, StorageMapReadAccess, StorageMapWriteAccess};
#[starknet::interface]
pub trait ICredentialContract<TContractState> {
    // Issuer functions
    fn issue_credential(ref self: TContractState, holder_id: felt252, user: ContractAddress) -> felt252;
    fn revoke_credential(ref self: TContractState, credential_hash: felt252);
    
    // Holder functions
    fn store_credential(ref self: TContractState, hash: felt252);
    fn get_my_credential(self: @TContractState) -> felt252;
    
    // Verifier functions
    fn verify_credential(self: @TContractState, credential_hash: felt252) -> bool;
}

#[starknet::contract]
mod CredentialContract {
    use starknet::storage::{Map, StorageMapReadAccess, StorageMapWriteAccess};
    use starknet::storage::{StoragePointerReadAccess, StoragePointerWriteAccess};
    use starknet::{ContractAddress, get_block_timestamp, get_caller_address};
    use core::poseidon::poseidon_hash_span;

    #[storage]
    struct Storage {
        // Credential registry: hash -> issuer (0 = revoked/invalid)
        credentials: Map<felt252, ContractAddress>,
        // Holder storage: holder -> their credential hash
        holder_credentials: Map<ContractAddress, felt252>,
    }



    #[event]
    #[derive(Drop, starknet::Event)]
    enum Event {
        CredentialIssued: CredentialIssued,
        CredentialRevoked: CredentialRevoked,
        CredentialStored: CredentialStored,
        CredentialVerified: CredentialVerified,
    }

    #[derive(Drop, starknet::Event)]
    struct CredentialIssued {
        #[key]
        issuer: ContractAddress,
        #[key]
        holder_id: felt252,
        credential_hash: felt252,
    }

    #[derive(Drop, starknet::Event)]
    struct CredentialRevoked {
        #[key]
        issuer: ContractAddress,
        credential_hash: felt252,
    }

    #[derive(Drop, starknet::Event)]
    struct CredentialStored {
        #[key]
        holder: ContractAddress,
        hash: felt252,
    }

    #[derive(Drop, starknet::Event)]
    struct CredentialVerified {
        #[key]
        verifier: ContractAddress,
        credential_hash: felt252,
        is_valid: bool,
    }

    // Hash generation utility
    fn generate_credential_hash(holder_id: felt252, issuer: ContractAddress, timestamp: u64) -> felt252 {
        let inputs = array![holder_id, issuer.into(), timestamp.into()];
        poseidon_hash_span(inputs.span())
    }

    #[abi(embed_v0)]
   pub impl CredentialContractImpl of super::ICredentialContract<ContractState> {
        fn issue_credential(ref self: ContractState, holder_id: felt252, user: ContractAddress) -> felt252 {
            let owner: ContractAddress = 1234.try_into().unwrap();
            let issuer: ContractAddress = 1354.try_into().unwrap();
            // let user: 
            let caller = get_caller_address();
            let timestamp = get_block_timestamp();
            
            // Generate unique credential hash
            let credential_hash = generate_credential_hash(holder_id, caller, timestamp);
            
            // Store credential with issuer as the value
            self.credentials.write(credential_hash, caller);
            
            self.emit(CredentialIssued {
                issuer: caller,
                holder_id,
                credential_hash,
            });
            
            credential_hash
        }

        fn revoke_credential(ref self: ContractState, credential_hash: felt252) {
            // let caller = get_caller_address();
            // let issuer = self.credentials.read(credential_hash);
            
            // Only the original issuer can revoke
            // assert(issuer == caller, 'Only issuer can revoke');
            // assert(!issuer.is_zero(), 'Credential does not exist');
            
            // Revoke by setting issuer to zero
            self.credentials.write(credential_hash, 0.try_into().unwrap());
            
            // self.emit(CredentialRevoked {
            //     issuer: caller,
            //     credential_hash,
            // });
        }

        fn store_credential(ref self: ContractState, hash: felt252) {
            let caller = get_caller_address();
            
            // Store the credential hash for this holder
            self.holder_credentials.write(caller, hash);
            
            self.emit(CredentialStored {
                holder: caller,
                hash,
            });
        }

        fn get_my_credential(self: @ContractState) -> felt252 {
            let caller = get_caller_address();
            self.holder_credentials.read(caller)
        }

        fn verify_credential(self: @ContractState, credential_hash: felt252) -> bool {
            let caller = get_caller_address();
            let issuer = self.credentials.read(credential_hash);
            let is_valid = issuer;
            
            // self.emit(CredentialVerified {
            //     verifier: caller,
            //     credential_hash,
            //     is_valid,
            // });
            
            is_valid
        }
    }
}