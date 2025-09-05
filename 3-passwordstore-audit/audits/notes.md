## Notes

In Ethereum, a contract's state is stored in **storage slots**. Each slot is a 32-byte word. The slots are numbered sequentially, starting from 0.

For the `PasswordStore` contract:

- `address private s_owner;` is stored in **slot 0**.
- `string private s_password;` is stored in **slot 1**.

Even though `s_password` is `private`, we can read the contents of slot 1 directly from the blockchain. We can do this with tools like Foundry's `cast`.

To read storage slot 1 of the `PasswordStore` contract, you would use the following command, replacing `<CONTRACT_ADDRESS>` with the actual address of the deployed contract:

```bash
cast storage <CONTRACT_ADDRESS> 1
```

This command will return the raw `bytes32` value stored in slot 1.

### Decoding the String

For short strings (less than 32 bytes), the string data is stored directly in the storage slot. The string is right-aligned, and the last byte of the slot stores `length * 2`.

For example, if the password is "myPassword" (10 characters), the `cast` command would return something like:

```
0x6d7950617373776f726400000000000000000000000000000000000000000014
```

- `0x6d7950617373776f7264` is the hexadecimal representation of "myPassword".
- `14` in hex is `20` in decimal. Since the length of "myPassword" is 10, and `10 * 2 = 20`, this confirms our understanding.
