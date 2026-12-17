exception Error of string
exception Verify_error of string

module Certificate = struct
    type t = Default | Chain of (Ssl.cert list ref)

    let from_file file = Chain (ref (Ssl.certs_from_file file))

    let from_path path =
        let entries =
            try Sys.readdir path
            with Sys_error msg -> raise (Error msg)
        in
        match (Array.fold_right (fun file certs ->
            let file_certs = try Ssl.certs_from_file (path ^ "/" ^ file) with _ -> [] in
            file_certs @ certs
        ) entries []) with
            | (_ :: _) as certs -> Chain (ref certs)
            | [] -> raise (Error ("no certs in path: " ^ path))

    let from_string data = Chain (ref (Ssl.certs_from_string data))

    let load_defaults () = Default

    let head_cert = function
        | Chain { contents = cert :: _ } -> cert
        | Default | Chain { contents = [] } -> raise (Error "not a cert")

    let get_alt_names crt = Ssl.cert_get_alt_names (head_cert crt)
    let get_not_before crt = Ssl.cert_get_not_before (head_cert crt)
    let get_not_after crt = Ssl.cert_get_not_after (head_cert crt)
    let get_issuer crt name = Ssl.cert_get_issuer (head_cert crt) name
    let get_subject crt name = Ssl.cert_get_subject (head_cert crt) name
    let next crt = match crt with
        | Default ->
            raise (Error "cannot call next on default crt chain")
        | Chain certs -> match !certs with | [_] | [] -> None | (_ :: tail) -> Some (Chain (ref tail))
    let add_pem crt pem =
        match crt with
            | Chain certs -> certs := !certs @ (Ssl.certs_from_string pem)
            | Default -> raise (Error "not a cert")
    let add_der crt der =
        match crt with
            | Chain certs -> certs := !certs @ [Ssl.cert_from_bytes der]
            | Default -> raise (Error "not a cert")
end

module Key = struct
    type t = Ssl.key

    external load_file : string -> bool option -> string option -> t = "ml_key_load_file"
    external read_pem : string -> bool -> string option -> t = "ml_key_read_pem"
    external read_der : bytes -> bool -> t = "ml_key_read_der"
end

module Digest = struct
  type algorithm =
    | MD5
    | SHA1
    | SHA224
    | SHA256
    | SHA384
    | SHA512
    | RIPEMD160

  external make : bytes -> algorithm -> bytes = "ml_digest_make"
  external sign : bytes -> Key.t -> algorithm -> bytes = "ml_digest_sign"
  external verify : bytes -> bytes -> Key.t -> algorithm -> bool = "ml_digest_verify"
end

module Config = struct
    type t = Ssl.ctx

    type verify_mode = None | Optional | Required 

    let create is_server = Ssl.create_ctx is_server
    let set_verify_mode conf verify_mode =
        Ssl.ctx_set_verify_mode conf (match verify_mode with | None -> 0 | Optional -> 1 | Required -> 2)

    let set_ca_chain conf crt =
        match crt with 
            | Certificate.Default -> ()
            | Certificate.Chain certs ->
                let store = Ssl.create_cert_store () in
                List.iter (fun cert -> Ssl.cert_store_add_cert store cert) !certs;
                Ssl.ctx_set_cert_store conf store
end

module Connection = struct
    type t = Ssl.ssl

    let create conf = Ssl.create conf

    let set_bio conn v send recv =
        Ssl.set_bio conn v send recv

    let supports_set_socket = true
    let set_socket conn sock = Ssl.set_socket conn sock
    
    let handshake conn = Ssl.handshake conn
    let read conn buf pos len =
        Ssl.read conn buf pos len

    let write conn buf pos len =
        Ssl.write conn buf pos len

    let get_peer_certificate conn = Option.map (fun crt -> Certificate.Chain (ref [crt])) (Ssl.get_peer_certificate conn)

    let set_hostname conn name = Ssl.set_hostname conn name
end
;;
Callback.register_exception "haxe_ssl_openssl_error" (Error "");
Callback.register_exception "haxe_ssl_openssl_verify_error" (Verify_error "")