local impiv = ...
local posix = require "posix"

local slurmpaths = { "/opt/software/slurm/lib", "/opt/software/slurm/lib64",
                     "/opt/slurm/lib64" }
local slurmpath = nil

for i,v in ipairs(slurmpaths) do
	if posix.stat(pathJoin(v,"libslurm.so"),"type") == "link" then
		slurmpath = v
		break
	end
end

if slurmpath then
	if posix.stat(pathJoin(slurmpath,"libslurm.so.36"),"type") == "link" then
		-- we need to use --whole for Slurm 20.11 which ships with .so.36
		-- older Slurms use .so.35 or older
		setenv("I_MPI_HYDRA_BOOTSTRAP_EXEC_EXTRA_ARGS", "--whole")
	else
		setenv("I_MPI_HYDRA_BOOTSTRAP_EXEC_EXTRA_ARGS", "--cpu-bind=none")
	end

	local slurm_pmi = "pmi2"
	-- PMIx support does not work on all clusters (Fir, Trillium, Nibi); getting
	-- strange errors
	--if convertToCanonical(impiv) >= convertToCanonical("2021.11")
	--   and posix.stat(pathJoin(slurmpath,"slurm/mpi_pmix.so"),"type") == "link" then
	--	-- 2021.11+ support PMIx, and then there is no need to set I_MPI_PMI_LIBRARY
	--	slurm_pmi = "pmix"
	--else
	if convertToCanonical(impiv) >= convertToCanonical("2021.9") then
		-- all Intel MPI versions in StdEnv/2023+: they all support PMI2
		setenv("I_MPI_PMI_LIBRARY", "libpmi2.so")
	elseif impiv == "2019.7" then
		setenv("I_MPI_PMI_LIBRARY", "libpmi2.so")
		setenv("I_MPI_HYDRA_TOPOLIB", "ipl")
	else
		if posix.stat(pathJoin(slurmpath,"libpmi.so"),"type") == "link" then
			setenv("I_MPI_PMI_LIBRARY", pathJoin(slurmpath,"libpmi.so"))
		end
	end
	setenv("SLURM_MPI_TYPE", slurm_pmi)
	-- RSNT_SLURM_MPI_TYPE is set so we can recover SLURM_MPI_TYPE after salloc
	setenv("RSNT_SLURM_MPI_TYPE", slurm_pmi)
end

if string.sub(impiv,1,4) == "2019" then
	setenv("I_MPI_LINK", "opt")
elseif string.sub(impiv,1,4) ~= "2021" then
	if os.getenv("RSNT_INTERCONNECT") == "omnipath" then
		setenv("I_MPI_FABRICS_LIST", "ofi,tmi,dapl,tcp,ofa")
	else
		setenv("I_MPI_FABRICS_LIST", "ofa,dapl,tmi,tcp,ofi")
	end
end

setenv("I_MPI_EXTRA_FILESYSTEM", "on")
