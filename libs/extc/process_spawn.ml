open Ctypes

module Native = Luv__C.Functions.Process
module Process = Luv__C.Types.Process
module Redirection = Process.Redirection

let null_string = from_voidp char null
let exit_callback = Native.get_trampoline ()

let string_array strings =
	let buffers = List.map CArray.of_string strings in
	let pointers = List.map CArray.start buffers @ [null_string] in
	buffers, CArray.of_list (ptr char) pointers

let spawn ~loop ~on_exit ?cwd ?environment ~verbatim ~hide ~stdio program args =
	let env = Option.value environment ~default:[] in
	if List.exists (fun (key, _) -> String.contains key '=') env then
		Error `EINVAL
	else begin
		let process = Luv.Handle.allocate Process.t in
		Luv.Handle.set_reference process (fun exit_status term_signal ->
			try on_exit process ~exit_status ~term_signal
			with exn -> Luv.Error.unhandled_exception exn);
		let arg_buffers, argv = string_array args in
		let env_buffers, envp = string_array (List.map (fun (key, value) -> key ^ "=" ^ value) env) in
		let path = CArray.of_string program in
		let directory = Option.map CArray.of_string cwd in
		let cwd_ptr = Option.fold ~none:null_string ~some:CArray.start directory in
		let redirections = CArray.make Redirection.t (Array.length stdio) in
		Array.iteri (fun index fd ->
			let entry = CArray.get redirections index in
			setf entry Redirection.flags Redirection.inherit_fd;
			setf entry Redirection.fd fd
		) stdio;
		let flags =
			(if verbatim then Process.Flag.windows_verbatim_arguments else 0) lor
			(if hide then Process.Flag.windows_hide else 0)
		in
		(* The native helper releases the OCaml runtime lock before uv_spawn.
		   The pointers in its options and in argv/envp do not own the
		   Ctypes buffers. Root their owners until libuv has finished using them. *)
		let root = Root.create (loop, process, path, directory, argv, arg_buffers, envp, env_buffers, redirections) in
		let result = Fun.protect ~finally:(fun () -> Root.release root) (fun () ->
			Native.spawn loop process exit_callback (CArray.start path)
				(CArray.start argv) (List.length args) (CArray.start envp) (List.length env)
				(Option.is_some environment) cwd_ptr (Option.is_some cwd)
				flags (CArray.length redirections) (CArray.start redirections) 0 0
		) in
		if result < 0 then Luv.Handle.close process ignore;
		Luv.Error.to_result process result
	end
