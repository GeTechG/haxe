open Globals
open Type

module Roots = Set.Make(Int)

type group = {
	id : int;
	file : string;
	types : module_type list;
	imports : Roots.t;
	deferred_statics : (path * string,unit) Hashtbl.t;
}

type plan = {
	groups : group array;
	owners : (path,int) Hashtbl.t;
}

let import_name id = Printf.sprintf "$hxGroup%d" id

(* An exported binding named then would make the namespace a thenable. *)
let binding_name name = "$hxExport$" ^ name

let specifier group = "./" ^ StringHelper.s_escape (Filename.basename group.file)

let import_class e = match (Texpr.skip e).eexpr with
	| TTypeExpr (TClassDecl c) when not (has_class_flag c CExtern || has_class_flag c CInterface) -> c
	| _ -> Error.abort "js.Syntax.dynamicImport expects a Haxe class reference" e.epos

let syntax_path = ["js"],"Syntax"

(* These types can be referenced by helpers emitted by genjs itself. *)
let runtime_types = [["js"],"Boot"; [],"HxOverrides"; ["haxe"; "iterators"],"ArrayIterator"]

let components nodes owners =
	let ids = Hashtbl.create 0 in
	let active = Hashtbl.create 0 in
	let stack = Stack.create () in
	let next = ref 0 in
	let rec visit owner path =
		let index = !next in
		incr next;
		Hashtbl.add active path index;
		Stack.push path stack;
		let low = ref index in
		List.iter (fun dep ->
			if Hashtbl.find_opt owners dep = Some owner then
				match Hashtbl.find_opt active dep with
				| Some index -> low := min !low index
				| None when not (Hashtbl.mem ids dep) -> low := min !low (visit owner dep)
				| None -> ()
		) (Hashtbl.find nodes path);
		if !low = index then begin
			let rec finish () =
				let member = Stack.pop stack in
				Hashtbl.remove active member;
				Hashtbl.add ids member index;
				if member <> path then finish ()
			in
			finish ()
		end;
		!low
	in
	Hashtbl.iter (fun path owner ->
		if owner <> 0 && not (Hashtbl.mem ids path) then ignore (visit owner path)
	) owners;
	ids

let make (com : Gctx.t) =
	let roots = Hashtbl.create 0 in
	let references f e =
		let rec visit ignored e =
			let add path = if not (List.mem path ignored) then f path in
			match e.eexpr with
			| TCall (ef,[target;callback]) ->
				(match (Texpr.skip ef).eexpr with
				| TField (_,FStatic (c,{cf_name = "dynamicImport"})) when c.cl_path = syntax_path ->
					let c = import_class target in
					Hashtbl.replace roots c.cl_path ();
					let callback_scope = match (Texpr.skip callback).eexpr with
						| TFunction _ -> c.cl_path :: ignored
						| _ -> ignored
					in
					visit callback_scope callback
				| _ -> Type.iter (visit ignored) e)
			| TTypeExpr t -> add (t_path t)
			| TNew (c,_,_) | TField (_,FStatic (c,_)) ->
				add c.cl_path;
				Type.iter (visit ignored) e
			| TCast (_,Some t) ->
				add (t_path t);
				Type.iter (visit ignored) e
			| _ -> Type.iter (visit ignored) e
		in
		visit [] e
	in
	let nodes = Hashtbl.create (List.length com.types) in
	let exposed = ref runtime_types in
	List.iter (fun t ->
		let deps = Hashtbl.create 0 in
		let add path = Hashtbl.replace deps path () in
		let expr = references add in
		(match t with
		| TClassDecl c ->
			Option.may (fun (parent,_) -> add parent.cl_path) c.cl_super;
			List.iter (fun (intf,_) -> add intf.cl_path) c.cl_implements;
			Option.may expr (TClass.get_cl_init c);
			let field cf = Option.may expr cf.cf_expr in
			Option.may field c.cl_constructor;
			List.iter field c.cl_ordered_fields;
			List.iter field c.cl_ordered_statics;
			if (has_class_flag c CExtern && not (Meta.has Meta.JsImport c.cl_meta))
				|| Meta.has Meta.Expose c.cl_meta
				|| List.exists (fun cf -> Meta.has Meta.Expose cf.cf_meta) c.cl_ordered_statics then
				exposed := c.cl_path :: !exposed
		| TEnumDecl e when not (has_enum_flag e EnExtern) -> ()
		| _ -> exposed := t_path t :: !exposed);
		Hashtbl.replace nodes (t_path t) (Hashtbl.fold (fun path () paths -> path :: paths) deps [])
	) com.types;
	let entry_deps = ref !exposed in
	Option.may (references (fun path -> entry_deps := path :: !entry_deps)) com.main.main_expr;
	let memberships = Hashtbl.create (Hashtbl.length nodes) in
	let rec reach id path = match Hashtbl.find_opt nodes path with
		| None -> ()
		| Some deps ->
			let seen = Option.default Roots.empty (Hashtbl.find_opt memberships path) in
			if not (Roots.mem id seen) then begin
				Hashtbl.replace memberships path (Roots.add id seen);
				List.iter (reach id) deps
			end
	in
	Hashtbl.fold (fun path () paths -> path :: paths) roots []
	|> List.sort compare
	|> List.iteri (fun i path -> reach (i + 1) path);
	List.iter (fun t ->
		let path = t_path t in
		if not (Hashtbl.mem memberships path) then reach 0 path
	) com.types;
	List.iter (reach 0) !entry_deps;
	(* An edge between deferred groups always points to a strict superset of
	   the source's roots. Cycles therefore stay in one declaration/init batch. *)
	let owners = Hashtbl.create (Hashtbl.length nodes) in
	let groups_by_roots = Hashtbl.create 0 in
	let next_id = ref 1 in
	List.iter (fun t ->
		let path = t_path t in
		let seen = Hashtbl.find memberships path in
		let id = if Roots.mem 0 seen then 0 else begin
			let key = Roots.elements seen in
			match Hashtbl.find_opt groups_by_roots key with
			| Some id -> id
			| None ->
				let id = !next_id in
				incr next_id;
				Hashtbl.add groups_by_roots key id;
				id
		end in
		Hashtbl.replace owners path id
	) com.types;
	let members = Array.make !next_id [] in
	let imports = Array.init !next_id (fun id -> if id = 0 then Roots.empty else Roots.singleton 0) in
	List.iter (fun t ->
		let path = t_path t in
		let id = Hashtbl.find owners path in
		members.(id) <- t :: members.(id);
		List.iter (fun dep -> match Hashtbl.find_opt owners dep with
			| Some dep_id when dep_id <> id -> imports.(id) <- Roots.add dep_id imports.(id)
			| _ -> ()
		) (Hashtbl.find nodes path)
	) com.types;
	let stem = Filename.chop_extension com.file in
	let components = components nodes owners in
	let groups = Array.mapi (fun id members ->
		let types = List.rev members in
		let deferred_statics = Hashtbl.create 0 in
		if id <> 0 then List.iter (function
			| TClassDecl c ->
				let component = Hashtbl.find_opt components c.cl_path in
				List.iter (fun f -> match f.cf_expr with
					| Some {eexpr = TFunction _} | None -> ()
					| Some expr ->
						let cyclic = ref false in
						references (fun dep ->
							if dep <> c.cl_path && Hashtbl.find_opt components dep = component then cyclic := true
						) expr;
						if !cyclic then Hashtbl.add deferred_statics (c.cl_path,f.cf_name) ()
				) c.cl_ordered_statics
			| _ -> ()
		) types;
		{
			id;
			file = if id = 0 then com.file else Printf.sprintf "%s.chunk-%d.mjs" stem id;
			types;
			imports = imports.(id);
			deferred_statics;
		}
	) members in
	{groups; owners}
