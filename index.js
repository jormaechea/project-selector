'use strict';

const { lstatSync } = require('fs');

const fs = require('fs-extra');
const path = require('path');
const prompts = require('prompts');
const Fuse = require('fuse.js')

const BASE_PATH = '/var/www/';

const maxDepth = 2;

const readProjects = (baseDir = '', remainingDepth = maxDepth) => {

	// Max depth reached
	if(remainingDepth === 0)
		return [];

	const dirContent = fs.readdirSync(path.join(BASE_PATH, baseDir));

	let result = [];

	dirContent.forEach(dirName => {

		const dirFullPath = path.join(BASE_PATH, baseDir, dirName);

		// Only check directories
		if(!lstatSync(dirFullPath).isDirectory())
			return;

		// Only check git projects
		if(fs.existsSync(path.join(BASE_PATH, baseDir, dirName, '.git')))
			return result.push(path.join(baseDir, dirName));

		// Recursive search
		result.push(...readProjects(path.join(baseDir, dirName), remainingDepth - 1))

	});

	return result;
};

const fuse = new Fuse([], {
	findAllMatches: true,
	threshold: 0.3,
	keys: ['title']
});

const promptProjects = projects => {

	const projectsChoices = projects.map(project => ({ title: project, value: project }));

	return prompts([
		{
			type: 'autocomplete',
			name: 'project',
			message: 'Select a project (you can start typing)',
			choices: projectsChoices,
			suggest: async (input, choices) => {
				fuse.setCollection(choices);
				return fuse.search(input)
					.map(({ item }) => item);

			}
		}
	], {
		onCancel: () => {
			console.log('Operation cancelled');
			process.exit(0);
		}
	})
};

const selectProject = project => {
	fs.writeFileSync(path.resolve(__dirname, '.selected-project'), project);
};

(async () => {

	selectProject('');

	const projects = readProjects();

	const { project } = await promptProjects(projects);

	selectProject(project)

})();